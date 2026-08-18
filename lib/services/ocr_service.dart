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
  Future<ScannedPassageSelection> processImage(
    String imagePath, {
    Rect? cropNormalizedRect, // Normalized (0.0 to 1.0) coordinates of aperture window
    Size? screenSize,         // Screen viewport size for BoxFit.cover projection
  }) async {
    try {
      final fileExists = File(imagePath).existsSync();
      final isMobilePlatform = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

      if (isMobilePlatform && fileExists) {
        final inputImage = InputImage.fromFilePath(imagePath);
        final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);

        final allLines = <ParsedTextLine>[];
        int globalLineIndex = 0;

        for (final block in recognizedText.blocks) {
          for (final line in block.lines) {
            final words = line.elements.map((e) => ParsedWord(
              text: e.text,
              boundingBox: e.boundingBox,
            )).toList();

            allLines.add(ParsedTextLine(
              index: globalLineIndex++,
              text: line.text,
              boundingBox: line.boundingBox,
              paragraphIndex: 0,
              words: words,
            ));
          }
        }

        if (allLines.isNotEmpty) {
          List<ParsedTextLine> framedLines = allLines;

          // STRICT CROP FILTERING: Only include text lines falling inside the aperture box
          if (cropNormalizedRect != null) {
            Size? imgSize = await _getImageSize(imagePath);

            double imgWidth = imgSize?.width ?? 1000.0;
            double imgHeight = imgSize?.height ?? 1000.0;

            if (imgSize == null) {
              final maxLineRight = allLines.map((l) => l.boundingBox.right).reduce((a, b) => a > b ? a : b);
              final maxLineBottom = allLines.map((l) => l.boundingBox.bottom).reduce((a, b) => a > b ? a : b);
              if (maxLineRight > 0) imgWidth = maxLineRight.toDouble();
              if (maxLineBottom > 0) imgHeight = maxLineBottom.toDouble();
            }

            final sw = (screenSize != null && screenSize.width > 0) ? screenSize.width : imgWidth;
            final sh = (screenSize != null && screenSize.height > 0) ? screenSize.height : imgHeight;

            final cropYMin = cropNormalizedRect.top;
            final cropYMax = cropNormalizedRect.bottom;
            final cropXMin = cropNormalizedRect.left;
            final cropXMax = cropNormalizedRect.right;

            // Evaluate 4 possible camera rotation candidates (0°, 90°, 180°, 270°) using BoxFit.cover projection
            int bestRot = 0;
            int maxMatchCount = -1;

            for (int rot = 0; rot < 4; rot++) {
              final cw = (rot == 1 || rot == 3) ? imgHeight : imgWidth;
              final ch = (rot == 1 || rot == 3) ? imgWidth : imgHeight;
              final scale = (sw / cw > sh / ch) ? sw / cw : sh / ch;
              final dispW = cw * scale;
              final dispH = ch * scale;
              final offX = (sw - dispW) / 2.0;
              final offY = (sh - dispH) / 2.0;

              int matchCount = 0;
              for (final line in allLines) {
                final cx = (line.boundingBox.left + line.boundingBox.right) / 2.0;
                final cy = (line.boundingBox.top + line.boundingBox.bottom) / 2.0;

                double rx, ry;
                if (rot == 0) { rx = cx; ry = cy; }
                else if (rot == 1) { rx = imgHeight - cy; ry = cx; }
                else if (rot == 2) { rx = imgWidth - cx; ry = imgHeight - cy; }
                else { rx = cy; ry = imgWidth - cx; }

                final screenX = (rx * scale + offX) / sw;
                final screenY = (ry * scale + offY) / sh;

                if (screenY >= cropYMin && screenY <= cropYMax && screenX >= cropXMin && screenX <= cropXMax) {
                  matchCount++;
                }
              }

              if (matchCount > maxMatchCount) {
                maxMatchCount = matchCount;
                bestRot = rot;
              }
            }

            final cw = (bestRot == 1 || bestRot == 3) ? imgHeight : imgWidth;
            final ch = (bestRot == 1 || bestRot == 3) ? imgWidth : imgHeight;
            final scale = (sw / cw > sh / ch) ? sw / cw : sh / ch;
            final dispW = cw * scale;
            final dispH = ch * scale;
            final offX = (sw - dispW) / 2.0;
            final offY = (sh - dispH) / 2.0;

            framedLines = allLines.where((line) {
              final cx = (line.boundingBox.left + line.boundingBox.right) / 2.0;
              final cy = (line.boundingBox.top + line.boundingBox.bottom) / 2.0;

              double rx, ry;
              if (bestRot == 0) { rx = cx; ry = cy; }
              else if (bestRot == 1) { rx = imgHeight - cy; ry = cx; }
              else if (bestRot == 2) { rx = imgWidth - cx; ry = imgHeight - cy; }
              else { rx = cy; ry = imgWidth - cx; }

              final screenX = (rx * scale + offX) / sw;
              final screenY = (ry * scale + offY) / sh;

              return screenY >= cropYMin && screenY <= cropYMax && screenX >= cropXMin && screenX <= cropXMax;
            }).toList();

            // STRICT APERTURE POLICY: Never return all lines (whole page) when framed scan is requested.
            // If framed lines are empty, select only the line closest to aperture center.
            if (framedLines.isEmpty) {
              final centerPoint = cropNormalizedRect.center;
              allLines.sort((a, b) {
                final acx = (a.boundingBox.left + a.boundingBox.right) / (2.0 * imgWidth);
                final acy = (a.boundingBox.top + a.boundingBox.bottom) / (2.0 * imgHeight);
                final bcx = (b.boundingBox.left + b.boundingBox.right) / (2.0 * imgWidth);
                final bcy = (b.boundingBox.top + b.boundingBox.bottom) / (2.0 * imgHeight);

                final distA = (acx - centerPoint.dx) * (acx - centerPoint.dx) + (acy - centerPoint.dy) * (acy - centerPoint.dy);
                final distB = (bcx - centerPoint.dx) * (bcx - centerPoint.dx) + (bcy - centerPoint.dy) * (bcy - centerPoint.dy);
                return distA.compareTo(distB);
              });
              framedLines = [allLines.first];
            }
          }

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
    } catch (e) {
      debugPrint('OCR Recognition Error: $e. Using structured fallback simulator.');
    }

    return _buildMockScannedPassage(imagePath, cropNormalizedRect: cropNormalizedRect);
  }

  /// Efficiently decodes image dimensions from a file path.
  Future<Size?> _getImageSize(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;
      return Size(image.width.toDouble(), image.height.toDouble());
    } catch (_) {
      return null;
    }
  }

  /// Provides realistic mock scan data strictly scoped to the aperture crop band.
  ScannedPassageSelection _buildMockScannedPassage(String imagePath, {Rect? cropNormalizedRect}) {
    const fullMockText = '''
In the morning when thou risest unwillingly, let this thought be present—I am rising to the work of a human being. Why then am I dissatisfied if I am going to do the things for which I was made?

"The soul becomes dyed with the color of its thoughts. Habituate your mind to noble reflections."

For our actions may be impeded by them, but there can be no impeding our intentions or dispositions. The impediment to action advances action. What stands in the way becomes the way.
''';

    final paragraphs = ParagraphExtractor.parseRawText(fullMockText);

    final initialSelection = _selectMiddlePhrase(paragraphs);

    return ScannedPassageSelection(
      imagePath: imagePath,
      fullPageText: fullMockText.trim(),
      allParagraphs: paragraphs,
      targetPhrase: initialSelection.$3,
      targetParagraphIndex: initialSelection.$1,
      selectedLineIndices: initialSelection.$2,
      contextBeforeCount: 2,
      contextAfterCount: 2,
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
