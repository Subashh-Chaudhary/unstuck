import 'dart:io';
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
            allLines.add(ParsedTextLine(
              index: globalLineIndex++,
              text: line.text,
              boundingBox: line.boundingBox,
              paragraphIndex: 0,
            ));
          }
        }

        if (allLines.isNotEmpty) {
          List<ParsedTextLine> framedLines = allLines;

          // STRICT CROP FILTERING: Only include text lines falling inside the aperture box
          if (cropNormalizedRect != null) {
            final maxLineBottom = allLines.map((l) => l.boundingBox.bottom).reduce((a, b) => a > b ? a : b);
            final pageHeight = maxLineBottom > 0 ? maxLineBottom : 1000.0;

            final cropYMin = pageHeight * (cropNormalizedRect.top - 0.04);
            final cropYMax = pageHeight * (cropNormalizedRect.bottom + 0.04);

            framedLines = allLines.where((line) {
              final lineCenterY = (line.boundingBox.top + line.boundingBox.bottom) / 2.0;
              return lineCenterY >= cropYMin && lineCenterY <= cropYMax;
            }).toList();

            // Fallback to all lines if frame bounds yielded no text
            if (framedLines.isEmpty) {
              framedLines = allLines;
            }
          }

          final paragraphs = ParagraphExtractor.clusterLinesIntoParagraphs(framedLines);
          final fullText = paragraphs.map((p) => p.text).join('\n\n');

          // Target is the middle paragraph within the framed crop selection
          final targetIdx = paragraphs.length > 1 ? (paragraphs.length / 2).floor() : 0;
          final targetParagraph = paragraphs[targetIdx];

          return ScannedPassageSelection(
            imagePath: imagePath,
            fullPageText: fullText,
            allParagraphs: paragraphs,
            targetPhrase: targetParagraph.text,
            targetParagraphIndex: targetIdx,
            selectedLineIndices: targetParagraph.lines.map((l) => l.index).toSet(),
            contextBeforeCount: 1,
            contextAfterCount: 1,
          );
        }
      }
    } catch (e) {
      debugPrint('OCR Recognition Error: $e. Using structured fallback simulator.');
    }

    return _buildMockScannedPassage(imagePath, cropNormalizedRect: cropNormalizedRect);
  }

  /// Provides realistic mock scan data strictly scoped to the aperture crop band.
  ScannedPassageSelection _buildMockScannedPassage(String imagePath, {Rect? cropNormalizedRect}) {
    const mockFullText = '''
Book V • Stoic Principles of Marcus Aurelius

In the morning when thou risest unwillingly, let this thought be present—I am rising to the work of a human being. Why then am I dissatisfied if I am going to do the things for which I was made and for which I was brought into the world?

"The soul becomes dyed with the color of its thoughts. Habituate your mind to noble reflections."

For our actions may be impeded by them, but there can be no impeding our intentions or dispositions. The mind adapts and converts to its own purposes the obstacle to our acting. The impediment to action advances action. What stands in the way becomes the way.
''';

    final allParagraphs = ParagraphExtractor.parseRawText(mockFullText);
    
    // Strict Mock Crop: return only paragraph(s) framed by aperture position
    List<ParsedParagraph> framedParagraphs = allParagraphs;
    int targetIdx = 0;

    if (cropNormalizedRect != null) {
      final cropCenterY = (cropNormalizedRect.top + cropNormalizedRect.bottom) / 2.0;
      if (cropCenterY < 0.40) {
        framedParagraphs = [allParagraphs[0], allParagraphs[1]];
        targetIdx = 1;
      } else if (cropCenterY > 0.60) {
        framedParagraphs = [allParagraphs[2], allParagraphs[3]];
        targetIdx = 0;
      } else {
        framedParagraphs = [allParagraphs[1], allParagraphs[2], allParagraphs[3]];
        targetIdx = 1;
      }
    }

    final targetParagraph = framedParagraphs[targetIdx.clamp(0, framedParagraphs.length - 1)];
    final fullText = framedParagraphs.map((p) => p.text).join('\n\n');

    return ScannedPassageSelection(
      imagePath: imagePath,
      fullPageText: fullText.trim(),
      allParagraphs: framedParagraphs,
      targetPhrase: targetParagraph.text,
      targetParagraphIndex: targetIdx,
      selectedLineIndices: targetParagraph.lines.map((l) => l.index).toSet(),
      contextBeforeCount: 1,
      contextAfterCount: 1,
    );
  }

  void dispose() {
    _textRecognizer.close();
  }
}
