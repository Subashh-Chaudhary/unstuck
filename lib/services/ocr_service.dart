import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/scanned_passage.dart';
import 'paragraph_extractor.dart';

/// Service that processes camera-scan images into structured [ScannedPassageSelection]
/// objects using on-device ML Kit OCR.
///
/// ### Usage flow
/// 1. Call [processImage] with the path to a JPEG/PNG taken by the scanner UI.
/// 2. Optionally supply [cropNormalizedRect] to restrict results to the crop
///    aperture shown on screen, and [sensorOrientation] to skip the rotation
///    heuristic.
/// 3. Receive a fully-structured [ScannedPassageSelection] ready for display.
/// 4. Call [dispose] when the service is no longer needed.
class OcrService {
  // ---------------------------------------------------------------------------
  // Configuration constants
  // ---------------------------------------------------------------------------

  /// Minimum fraction of a line's height that must overlap vertically with the
  /// crop aperture for the line to be included.  0.6 = 60 % overlap required.
  static const double _cropOverlapThreshold = 0.6;

  /// Y-band tolerance (pixels) when sorting lines spatially.  Lines whose top
  /// edges differ by less than this value are considered to be on the same row
  /// and are broken by their left X position instead.
  static const double _rowBandTolerance = 12.0;

  /// Lines shorter than this character count (after trimming) are considered
  /// OCR noise and dropped before paragraph clustering.
  static const int _minLineChars = 2;

  /// Two bounding boxes are considered duplicates when their intersection-over-
  /// union (IoU) exceeds this threshold.  ML Kit occasionally emits the same
  /// physical text line twice from adjacent block boundaries.
  static const double _deduplicationIouThreshold = 0.6;

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Performs OCR on [imagePath] and returns a structured passage selection.
  ///
  /// - [cropNormalizedRect]: Normalized (0–1) crop aperture rectangle.  When
  ///   provided, only text lines that substantially overlap this region are kept.
  /// - [screenSize]: Viewport size used to project image coordinates onto the
  ///   screen coordinate system for crop filtering.
  /// - [sensorOrientation]: Camera sensor rotation in degrees (0, 90, 180, 270).
  ///   When provided the correct rotation is used directly; otherwise all four
  ///   rotations are evaluated heuristically.
  Future<ScannedPassageSelection> processImage(
    String imagePath, {
    Rect? cropNormalizedRect,
    Size? screenSize,
    int? sensorOrientation,
  }) async {
    try {
      final fileExists = File(imagePath).existsSync();
      final isMobilePlatform =
          !kIsWeb && (Platform.isAndroid || Platform.isIOS);

      if (!isMobilePlatform || !fileExists) {
        return _buildEmptyScannedPassage(imagePath);
      }

      final inputImage = InputImage.fromFilePath(imagePath);
      final RecognizedText recognizedText =
          await _textRecognizer.processImage(inputImage);

      // -----------------------------------------------------------------------
      // Step 1 – Collect all lines from ML Kit blocks.
      // ML Kit block order is NOT guaranteed to be reading order.
      // -----------------------------------------------------------------------
      final rawLines = <ParsedTextLine>[];
      for (final block in recognizedText.blocks) {
        for (final line in block.lines) {
          // Drop obvious noise before even adding to the list.
          final trimmed = line.text.trim();
          if (trimmed.length < _minLineChars) continue;

          final words = line.elements
              .map((e) => ParsedWord(
                    text: e.text,
                    boundingBox: e.boundingBox,
                  ))
              .toList();

          rawLines.add(ParsedTextLine(
            index: 0, // Reassigned after spatial sort below.
            text: trimmed,
            boundingBox: line.boundingBox,
            paragraphIndex: 0,
            words: words,
          ));
        }
      }

      if (rawLines.isEmpty) return _buildEmptyScannedPassage(imagePath);

      // -----------------------------------------------------------------------
      // Step 2 – Spatial sort: top-to-bottom, left-to-right.
      // -----------------------------------------------------------------------
      rawLines.sort((a, b) {
        final yDiff = a.boundingBox.top.compareTo(b.boundingBox.top);
        if (yDiff.abs() > _rowBandTolerance) return yDiff;
        return a.boundingBox.left.compareTo(b.boundingBox.left);
      });

      // -----------------------------------------------------------------------
      // Step 3 – Deduplicate lines that ML Kit emitted twice from adjacent
      // block boundaries (IoU > _deduplicationIouThreshold).
      // -----------------------------------------------------------------------
      final dedupedLines = _deduplicateLines(rawLines);

      // -----------------------------------------------------------------------
      // Step 4 – Assign final reading-order indices.
      // -----------------------------------------------------------------------
      final allLines = dedupedLines
          .asMap()
          .entries
          .map((e) => ParsedTextLine(
                index: e.key,
                text: e.value.text,
                boundingBox: e.value.boundingBox,
                paragraphIndex: 0,
                words: e.value.words,
              ))
          .toList();

      // -----------------------------------------------------------------------
      // Step 5 – Crop filtering (when a crop aperture is supplied).
      // -----------------------------------------------------------------------
      List<ParsedTextLine> framedLines = allLines;

      if (cropNormalizedRect != null) {
        final Size? imgSize = await _getImageSize(imagePath);

        final double imgWidth;
        final double imgHeight;

        if (imgSize != null) {
          imgWidth = imgSize.width;
          imgHeight = imgSize.height;
        } else {
          // Derive dimensions from OCR bounding boxes as a fallback.
          imgWidth = allLines
              .map((l) => l.boundingBox.right)
              .reduce((a, b) => a > b ? a : b)
              .clamp(100.0, 10000.0);
          imgHeight = allLines
              .map((l) => l.boundingBox.bottom)
              .reduce((a, b) => a > b ? a : b)
              .clamp(100.0, 10000.0);
        }

        final sw = (screenSize != null && screenSize.width > 0)
            ? screenSize.width
            : imgWidth;
        final sh = (screenSize != null && screenSize.height > 0)
            ? screenSize.height
            : imgHeight;

        final cropYMin = cropNormalizedRect.top;
        final cropYMax = cropNormalizedRect.bottom;
        final cropXMin = cropNormalizedRect.left;
        final cropXMax = cropNormalizedRect.right;

        // Determine the best rotation (provided by caller or heuristic).
        final bestRot = _resolveBestRotation(
          allLines: allLines,
          sensorOrientation: sensorOrientation,
          imgWidth: imgWidth,
          imgHeight: imgHeight,
          sw: sw,
          sh: sh,
          cropXMin: cropXMin,
          cropXMax: cropXMax,
          cropYMin: cropYMin,
          cropYMax: cropYMax,
        );

        // Apply final projection and filter.
        final cw = (bestRot == 1 || bestRot == 3) ? imgHeight : imgWidth;
        final ch = (bestRot == 1 || bestRot == 3) ? imgWidth : imgHeight;
        final scale = (sw / cw > sh / ch) ? sw / cw : sh / ch;
        final offX = (sw - cw * scale) / 2.0;
        final offY = (sh - ch * scale) / 2.0;

        framedLines = allLines.where((line) {
          final proj = _projectLineToScreen(
            line: line,
            rotation: bestRot,
            imgWidth: imgWidth,
            imgHeight: imgHeight,
            scale: scale,
            offX: offX,
            offY: offY,
            sw: sw,
            sh: sh,
          );

          // Require ≥ _cropOverlapThreshold vertical overlap AND horizontal
          // centre inside the crop aperture.
          final overlapTop = proj.normTop.clamp(cropYMin, cropYMax);
          final overlapBot = proj.normBot.clamp(cropYMin, cropYMax);
          final lineHeight = (proj.normBot - proj.normTop).clamp(0.001, 1.0);
          final verticalRatio = (overlapBot - overlapTop) / lineHeight;
          final horizCenter = (proj.normLeft + proj.normRight) / 2.0;

          return verticalRatio >= _cropOverlapThreshold &&
              horizCenter >= cropXMin &&
              horizCenter <= cropXMax;
        }).toList()
          // Re-sort after filtering to preserve reading order.
          ..sort((a, b) {
            final yDiff = a.boundingBox.top.compareTo(b.boundingBox.top);
            if (yDiff.abs() > _rowBandTolerance) return yDiff;
            return a.boundingBox.left.compareTo(b.boundingBox.left);
          });
      }

      if (framedLines.isEmpty) return _buildEmptyScannedPassage(imagePath);

      // -----------------------------------------------------------------------
      // Step 6 – Cluster into paragraphs and build the result.
      // -----------------------------------------------------------------------
      final paragraphs =
          ParagraphExtractor.clusterLinesIntoParagraphs(framedLines);
      if (paragraphs.isEmpty) return _buildEmptyScannedPassage(imagePath);

      final fullText = paragraphs.map((p) => p.text).join('\n\n');
      final initialSelection = _selectMiddlePhrase(paragraphs);

      return ScannedPassageSelection(
        imagePath: imagePath,
        fullPageText: fullText,
        allParagraphs: paragraphs,
        targetPhrase: initialSelection.$3,
        targetParagraphIndex: initialSelection.$1,
        selectedLineIndices: initialSelection.$2,
        contextBeforeCount: 2,
        contextAfterCount: 2,
      );
    } catch (e, st) {
      debugPrint('OCR Recognition Error: $e\n$st');
    }

    return _buildEmptyScannedPassage(imagePath);
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Removes near-duplicate lines produced by ML Kit at block boundaries.
  ///
  /// Two lines are duplicates when their bounding-box IoU exceeds
  /// [_deduplicationIouThreshold].  The first occurrence (already in spatial
  /// reading order) is retained.
  static List<ParsedTextLine> _deduplicateLines(List<ParsedTextLine> lines) {
    final kept = <ParsedTextLine>[];
    for (final candidate in lines) {
      bool isDuplicate = false;
      for (final existing in kept) {
        if (_iou(candidate.boundingBox, existing.boundingBox) >
            _deduplicationIouThreshold) {
          isDuplicate = true;
          break;
        }
      }
      if (!isDuplicate) kept.add(candidate);
    }
    return kept;
  }

  /// Intersection-over-Union of two [Rect]s.
  static double _iou(Rect a, Rect b) {
    final interLeft = a.left > b.left ? a.left : b.left;
    final interTop = a.top > b.top ? a.top : b.top;
    final interRight = a.right < b.right ? a.right : b.right;
    final interBottom = a.bottom < b.bottom ? a.bottom : b.bottom;

    if (interRight <= interLeft || interBottom <= interTop) return 0.0;

    final interArea = (interRight - interLeft) * (interBottom - interTop);
    final unionArea = a.width * a.height + b.width * b.height - interArea;
    return unionArea > 0 ? interArea / unionArea : 0.0;
  }

  /// Determines the best image rotation to align OCR bounding boxes with the
  /// on-screen crop aperture.
  ///
  /// When [sensorOrientation] is supplied by the caller it is used directly.
  /// Otherwise all four 90° candidates are scored and the one that places the
  /// most line centres inside the crop window wins.
  static int _resolveBestRotation({
    required List<ParsedTextLine> allLines,
    required int? sensorOrientation,
    required double imgWidth,
    required double imgHeight,
    required double sw,
    required double sh,
    required double cropXMin,
    required double cropXMax,
    required double cropYMin,
    required double cropYMax,
  }) {
    if (sensorOrientation != null) {
      return (sensorOrientation ~/ 90).clamp(0, 3);
    }

    int bestRot = 0;
    int maxMatchCount = -1;

    for (int rot = 0; rot < 4; rot++) {
      final cw = (rot == 1 || rot == 3) ? imgHeight : imgWidth;
      final ch = (rot == 1 || rot == 3) ? imgWidth : imgHeight;
      final scale = (sw / cw > sh / ch) ? sw / cw : sh / ch;
      final offX = (sw - cw * scale) / 2.0;
      final offY = (sh - ch * scale) / 2.0;

      int matchCount = 0;
      for (final line in allLines) {
        final cx = (line.boundingBox.left + line.boundingBox.right) / 2.0;
        final cy = (line.boundingBox.top + line.boundingBox.bottom) / 2.0;
        double rx, ry;
        if (rot == 0) {
          rx = cx;
          ry = cy;
        } else if (rot == 1) {
          rx = imgHeight - cy;
          ry = cx;
        } else if (rot == 2) {
          rx = imgWidth - cx;
          ry = imgHeight - cy;
        } else {
          rx = cy;
          ry = imgWidth - cx;
        }
        final screenX = (rx * scale + offX) / sw;
        final screenY = (ry * scale + offY) / sh;
        if (screenY >= cropYMin &&
            screenY <= cropYMax &&
            screenX >= cropXMin &&
            screenX <= cropXMax) {
          matchCount++;
        }
      }

      if (matchCount > maxMatchCount) {
        maxMatchCount = matchCount;
        bestRot = rot;
      }
    }

    return bestRot;
  }

  /// Normalised projection result for a single text line.
  static ({
    double normTop,
    double normBot,
    double normLeft,
    double normRight,
  }) _projectLineToScreen({
    required ParsedTextLine line,
    required int rotation,
    required double imgWidth,
    required double imgHeight,
    required double scale,
    required double offX,
    required double offY,
    required double sw,
    required double sh,
  }) {
    double lineTop, lineBot, lineLeft, lineRight;

    switch (rotation) {
      case 0:
        lineTop = line.boundingBox.top;
        lineBot = line.boundingBox.bottom;
        lineLeft = line.boundingBox.left;
        lineRight = line.boundingBox.right;
      case 1:
        lineTop = imgHeight - line.boundingBox.right;
        lineBot = imgHeight - line.boundingBox.left;
        lineLeft = line.boundingBox.top;
        lineRight = line.boundingBox.bottom;
      case 2:
        lineTop = imgHeight - line.boundingBox.bottom;
        lineBot = imgHeight - line.boundingBox.top;
        lineLeft = imgWidth - line.boundingBox.right;
        lineRight = imgWidth - line.boundingBox.left;
      default: // 3
        lineTop = line.boundingBox.left;
        lineBot = line.boundingBox.right;
        lineLeft = imgWidth - line.boundingBox.bottom;
        lineRight = imgWidth - line.boundingBox.top;
    }

    return (
      normTop: (lineTop * scale + offY) / sh,
      normBot: (lineBot * scale + offY) / sh,
      normLeft: (lineLeft * scale + offX) / sw,
      normRight: (lineRight * scale + offX) / sw,
    );
  }

  /// Efficiently decodes image dimensions without full bitmap decoding by
  /// reading only the file header (JPEG SOF / PNG IHDR).
  Future<Size?> _getImageSize(String path) async {
    try {
      final file = File(path);
      if (!file.existsSync()) return null;

      final raf = await file.open(mode: FileMode.read);
      try {
        final length = await raf.length();
        final bytesToRead = length < 32768 ? length : 32768;
        final buffer = await raf.read(bytesToRead);

        // PNG: magic bytes 0x89504E47, dimensions at offsets 16–23.
        if (buffer.length >= 24 &&
            buffer[0] == 0x89 &&
            buffer[1] == 0x50 &&
            buffer[2] == 0x4E &&
            buffer[3] == 0x47) {
          final width = (buffer[16] << 24) |
              (buffer[17] << 16) |
              (buffer[18] << 8) |
              buffer[19];
          final height = (buffer[20] << 24) |
              (buffer[21] << 16) |
              (buffer[22] << 8) |
              buffer[23];
          return Size(width.toDouble(), height.toDouble());
        }

        // JPEG: magic 0xFFD8, walk markers to find SOF.
        if (buffer.length >= 2 &&
            buffer[0] == 0xFF &&
            buffer[1] == 0xD8) {
          int offset = 2;
          while (offset < buffer.length - 8) {
            if (buffer[offset] != 0xFF) {
              offset++;
              continue;
            }
            final marker = buffer[offset + 1];
            if ((marker >= 0xC0 && marker <= 0xC3) ||
                (marker >= 0xC5 && marker <= 0xC7) ||
                (marker >= 0xC9 && marker <= 0xCB) ||
                (marker >= 0xCD && marker <= 0xCF)) {
              final h = (buffer[offset + 5] << 8) | buffer[offset + 6];
              final w = (buffer[offset + 7] << 8) | buffer[offset + 8];
              return Size(w.toDouble(), h.toDouble());
            }
            final segmentLength =
                (buffer[offset + 2] << 8) | buffer[offset + 3];
            if (segmentLength < 2) break; // Malformed; avoid infinite loop.
            offset += 2 + segmentLength;
          }
        }
      } finally {
        await raf.close();
      }

      // Fallback: full codec decode (only reached for exotic formats).
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return Size(
        frame.image.width.toDouble(),
        frame.image.height.toDouble(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns an empty [ScannedPassageSelection] for [imagePath].
  ScannedPassageSelection _buildEmptyScannedPassage(String imagePath) {
    return ScannedPassageSelection(
      imagePath: imagePath,
      fullPageText: '',
      allParagraphs: const [],
      targetPhrase: '',
      targetParagraphIndex: -1,
      selectedLineIndices: const {},
      contextBeforeCount: 0,
      contextAfterCount: 0,
    );
  }

  /// Selects a representative phrase from the middle paragraph of [paragraphs].
  ///
  /// Returns a record of `(paragraphIndex, {phraseIndex}, phraseText)`.
  static (int, Set<int>, String) _selectMiddlePhrase(
      List<ParsedParagraph> paragraphs) {
    if (paragraphs.isEmpty) return (-1, {}, '');

    final targetIdx =
        paragraphs.length > 1 ? (paragraphs.length / 2).floor() : 0;
    final targetParagraph = paragraphs[targetIdx];

    final phraseRegex = RegExp(r'[^.!?;]+[.!?;]*');
    final phrases = phraseRegex
        .allMatches(targetParagraph.text)
        .map((m) => m.group(0)?.trim() ?? '')
        .where((t) => t.isNotEmpty)
        .toList();

    if (phrases.isEmpty) {
      return (targetIdx, {0}, targetParagraph.text);
    }

    final middlePhraseIdx = (phrases.length / 2).floor();
    return (targetIdx, {middlePhraseIdx}, phrases[middlePhraseIdx]);
  }

  void dispose() {
    _textRecognizer.close();
  }
}
