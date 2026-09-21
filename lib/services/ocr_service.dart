import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/scanned_passage.dart';
import 'paragraph_extractor.dart';

/// Service interface for processing page scan images into structured paragraphs and lines,
/// strictly filtering text to lines falling inside the scanner crop aperture.
class OcrService {
  final TextRecognizer _textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  /// Performs OCR text extraction on the provided image file path, strictly extracting text within the crop aperture.
  ///
  /// [sensorOrientation]: The camera sensor rotation in degrees (0, 90, 180, 270).
  /// When provided by the caller (from [CameraController.value.deviceOrientation]),
  /// it is used directly. When null, all four rotations are tried heuristically.
  Future<ScannedPassageSelection> processImage(
    String imagePath, {
    Rect? cropNormalizedRect, // Normalized (0.0–1.0) coordinates of the aperture window
    Size? screenSize,         // Screen viewport size for BoxFit.cover projection
    int? sensorOrientation,   // Camera sensor rotation: 0 | 90 | 180 | 270
  }) async {
    try {
      final fileExists = File(imagePath).existsSync();
      final isMobilePlatform = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

      if (isMobilePlatform && fileExists) {
        final inputImage = InputImage.fromFilePath(imagePath);
        final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);

        // Collect all lines from ML Kit (order is NOT guaranteed to be reading order).
        final rawLines = <ParsedTextLine>[];
        for (final block in recognizedText.blocks) {
          for (final line in block.lines) {
            final words = line.elements.map((e) => ParsedWord(
              text: e.text,
              boundingBox: e.boundingBox,
            )).toList();

            rawLines.add(ParsedTextLine(
              index: 0, // Placeholder; reassigned after spatial sort below.
              text: line.text,
              boundingBox: line.boundingBox,
              paragraphIndex: 0,
              words: words,
            ));
          }
        }

        // Sort spatially (top-to-bottom, then left-to-right) so reading order
        // is correct regardless of the order ML Kit returned blocks.
        rawLines.sort((a, b) {
          final yDiff = a.boundingBox.top.compareTo(b.boundingBox.top);
          if (yDiff.abs() > 12) return yDiff;
          return a.boundingBox.left.compareTo(b.boundingBox.left);
        });

        // Assign globalLineIndex in reading order.
        final allLines = rawLines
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

        if (allLines.isNotEmpty) {
          List<ParsedTextLine> framedLines = allLines;

          // STRICT CROP FILTERING: Only include text lines whose bounding box
          // overlaps ≥60% vertically with the aperture rectangle.
          if (cropNormalizedRect != null) {
            final Size? imgSize = await _getImageSize(imagePath);

            double imgWidth;
            double imgHeight;

            if (imgSize != null) {
              imgWidth = imgSize.width;
              imgHeight = imgSize.height;
            } else {
              // Derive from OCR bounding boxes — far more accurate than 1000×1000.
              imgWidth = allLines
                  .map((l) => l.boundingBox.right)
                  .reduce((a, b) => a > b ? a : b)
                  .clamp(100.0, 10000.0);
              imgHeight = allLines
                  .map((l) => l.boundingBox.bottom)
                  .reduce((a, b) => a > b ? a : b)
                  .clamp(100.0, 10000.0);
            }

            final sw = (screenSize != null && screenSize.width > 0) ? screenSize.width : imgWidth;
            final sh = (screenSize != null && screenSize.height > 0) ? screenSize.height : imgHeight;

            final cropYMin = cropNormalizedRect.top;
            final cropYMax = cropNormalizedRect.bottom;
            final cropXMin = cropNormalizedRect.left;
            final cropXMax = cropNormalizedRect.right;

            // Determine the best rotation candidate.
            // When the caller supplies the real sensor orientation, use it directly.
            // Otherwise, evaluate all 4 candidates and pick the one where lines
            // are most concentrated inside the crop box (heuristic).
            int bestRot;
            if (sensorOrientation != null) {
              bestRot = (sensorOrientation ~/ 90).clamp(0, 3);
            } else {
              bestRot = 0;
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
                  if (rot == 0)      { rx = cx; ry = cy; }
                  else if (rot == 1) { rx = imgHeight - cy; ry = cx; }
                  else if (rot == 2) { rx = imgWidth - cx; ry = imgHeight - cy; }
                  else               { rx = cy; ry = imgWidth - cx; }
                  final screenX = (rx * scale + offX) / sw;
                  final screenY = (ry * scale + offY) / sh;
                  if (screenY >= cropYMin && screenY <= cropYMax &&
                      screenX >= cropXMin && screenX <= cropXMax) {
                    matchCount++;
                  }
                }
                if (matchCount > maxMatchCount) {
                  maxMatchCount = matchCount;
                  bestRot = rot;
                }
              }
            }

            // Apply final projection using the best/known rotation.
            final cw = (bestRot == 1 || bestRot == 3) ? imgHeight : imgWidth;
            final ch = (bestRot == 1 || bestRot == 3) ? imgWidth : imgHeight;
            final scale = (sw / cw > sh / ch) ? sw / cw : sh / ch;
            final offX = (sw - cw * scale) / 2.0;
            final offY = (sh - ch * scale) / 2.0;

            framedLines = allLines.where((line) {
              // Rotate the bounding box corners into screen space.
              double lineTop, lineBot, lineLeft, lineRight;
              if (bestRot == 0) {
                lineTop = line.boundingBox.top;
                lineBot = line.boundingBox.bottom;
                lineLeft = line.boundingBox.left;
                lineRight = line.boundingBox.right;
              } else if (bestRot == 1) {
                lineTop = imgHeight - line.boundingBox.right;
                lineBot = imgHeight - line.boundingBox.left;
                lineLeft = line.boundingBox.top;
                lineRight = line.boundingBox.bottom;
              } else if (bestRot == 2) {
                lineTop = imgHeight - line.boundingBox.bottom;
                lineBot = imgHeight - line.boundingBox.top;
                lineLeft = imgWidth - line.boundingBox.right;
                lineRight = imgWidth - line.boundingBox.left;
              } else {
                lineTop = line.boundingBox.left;
                lineBot = line.boundingBox.right;
                lineLeft = imgWidth - line.boundingBox.bottom;
                lineRight = imgWidth - line.boundingBox.top;
              }

              // Project to normalised screen coordinates.
              final normTop    = (lineTop  * scale + offY) / sh;
              final normBot    = (lineBot  * scale + offY) / sh;
              final normLeft   = (lineLeft  * scale + offX) / sw;
              final normRight  = (lineRight * scale + offX) / sw;

              // Require ≥60% vertical overlap AND horizontal centre inside the crop.
              final overlapTop    = normTop.clamp(cropYMin, cropYMax);
              final overlapBot    = normBot.clamp(cropYMin, cropYMax);
              final lineHeight    = (normBot - normTop).clamp(0.001, 1.0);
              final verticalRatio = (overlapBot - overlapTop) / lineHeight;

              final horizCenter = (normLeft + normRight) / 2.0;

              return verticalRatio >= 0.6 &&
                     horizCenter >= cropXMin &&
                     horizCenter <= cropXMax;
            }).toList()
            // Re-sort after filtering to preserve top-to-bottom reading order.
            ..sort((a, b) {
              final yDiff = a.boundingBox.top.compareTo(b.boundingBox.top);
              if (yDiff.abs() > 12) return yDiff;
              return a.boundingBox.left.compareTo(b.boundingBox.left);
            });
          }

          if (framedLines.isNotEmpty) {
            final paragraphs = ParagraphExtractor.clusterLinesIntoParagraphs(framedLines);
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
          }
        }
      }
    } catch (e) {
      debugPrint('OCR Recognition Error: $e');
    }

    return _buildEmptyScannedPassage(imagePath);
  }

  /// Efficiently decodes image dimensions from a file path without full bitmap decoding.
  Future<Size?> _getImageSize(String path) async {
    try {
      final file = File(path);
      if (!file.existsSync()) return null;

      // Fast path: try reading first 32KB to extract JPEG/PNG headers directly
      final raf = await file.open(mode: FileMode.read);
      try {
        final length = await raf.length();
        final bytesToRead = length < 32768 ? length : 32768;
        final buffer = await raf.read(bytesToRead);

        if (buffer.length >= 8 &&
            buffer[0] == 0x89 &&
            buffer[1] == 0x50 &&
            buffer[2] == 0x4E &&
            buffer[3] == 0x47) {
          // PNG format: width & height are at offset 16 and 20 (big-endian 32-bit int)
          if (buffer.length >= 24) {
            final width = (buffer[16] << 24) | (buffer[17] << 16) | (buffer[18] << 8) | buffer[19];
            final height = (buffer[20] << 24) | (buffer[21] << 16) | (buffer[22] << 8) | buffer[23];
            return Size(width.toDouble(), height.toDouble());
          }
        } else if (buffer.length >= 2 && buffer[0] == 0xFF && buffer[1] == 0xD8) {
          // JPEG format: walk markers to find SOF (0xFF, 0xC0..0xCF except 0xC4/0xC8/0xCC)
          int offset = 2;
          while (offset < buffer.length - 8) {
            if (buffer[offset] != 0xFF) {
              offset++;
              continue;
            }
            final marker = buffer[offset + 1];
            // SOF0..SOF15 markers (excluding DHT, JPG, DAC)
            if ((marker >= 0xC0 && marker <= 0xC3) ||
                (marker >= 0xC5 && marker <= 0xC7) ||
                (marker >= 0xC9 && marker <= 0xCB) ||
                (marker >= 0xCD && marker <= 0xCF)) {
              final height = (buffer[offset + 5] << 8) | buffer[offset + 6];
              final width = (buffer[offset + 7] << 8) | buffer[offset + 8];
              return Size(width.toDouble(), height.toDouble());
            }
            // Move past this segment
            final segmentLength = (buffer[offset + 2] << 8) | buffer[offset + 3];
            offset += 2 + segmentLength;
          }
        }
      } finally {
        await raf.close();
      }

      // Fallback: instantiateImageCodec
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      return Size(image.width.toDouble(), image.height.toDouble());
    } catch (_) {
      return null;
    }
  }

  /// Returns an empty scanned passage selection when no text is detected.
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

  static (int, Set<int>, String) _selectMiddlePhrase(List<ParsedParagraph> paragraphs) {
    if (paragraphs.isEmpty) return (-1, {}, '');
    
    final targetIdx = paragraphs.length > 1 ? (paragraphs.length / 2).floor() : 0;
    final targetParagraph = paragraphs[targetIdx];

    final RegExp phraseRegex = RegExp(r'[^.!?;]+[.!?;]*');
    final matches = phraseRegex.allMatches(targetParagraph.text);
    final phrases = <String>[];
    for (final match in matches) {
      final text = match.group(0)?.trim() ?? '';
      if (text.isNotEmpty) phrases.add(text);
    }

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
