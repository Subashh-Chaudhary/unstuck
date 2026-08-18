import 'dart:ui';
import '../models/scanned_passage.dart';

/// Service responsible for spatial grouping of text lines into coherent paragraphs,
/// and computing surrounding context.
class ParagraphExtractor {
  /// Clusters raw text lines into structured [ParsedParagraph] objects.
  static List<ParsedParagraph> clusterLinesIntoParagraphs(List<ParsedTextLine> rawLines) {
    if (rawLines.isEmpty) return [];

    final sortedLines = List<ParsedTextLine>.from(rawLines)
      ..sort((a, b) => a.index.compareTo(b.index));

    final paragraphs = <ParsedParagraph>[];
    List<ParsedTextLine> currentGroup = [sortedLines.first];

    for (int i = 1; i < sortedLines.length; i++) {
      final prevLine = sortedLines[i - 1];
      final currLine = sortedLines[i];

      final prevHeight = prevLine.boundingBox.height > 0 ? prevLine.boundingBox.height : 16.0;
      final verticalGap = currLine.boundingBox.top - prevLine.boundingBox.bottom;

      // If gap exceeds 1.45x line height or lines are indented dramatically, start a new paragraph
      if (verticalGap > prevHeight * 1.45 || verticalGap < -prevHeight * 0.5) {
        paragraphs.add(_createParagraphFromGroup(paragraphs.length, currentGroup));
        currentGroup = [currLine];
      } else {
        currentGroup.add(currLine);
      }
    }

    if (currentGroup.isNotEmpty) {
      paragraphs.add(_createParagraphFromGroup(paragraphs.length, currentGroup));
    }

    return paragraphs;
  }

  /// Parses raw string (with line breaks) into structured paragraphs when bounding boxes are un-computed.
  static List<ParsedParagraph> parseRawText(String fullText) {
    final rawBlocks = fullText.split(RegExp(r'\n\s*\n+'));
    final paragraphs = <ParsedParagraph>[];
    int lineCounter = 0;

    for (int pIdx = 0; pIdx < rawBlocks.length; pIdx++) {
      final blockStr = rawBlocks[pIdx].trim();
      if (blockStr.isEmpty) continue;

      final linesStr = blockStr.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
      final groupLines = <ParsedTextLine>[];

      double top = pIdx * 100.0;
      for (final line in linesStr) {
        final wordsStr = line.split(RegExp(r'\s+'));
        final lineWords = <ParsedWord>[];
        double wordLeft = 20.0;
        const double avgCharWidth = 7.5;

        for (final w in wordsStr) {
          final wordWidth = (w.length * avgCharWidth).clamp(20.0, 180.0);
          lineWords.add(ParsedWord(
            text: w,
            boundingBox: Rect.fromLTWH(wordLeft, top, wordWidth, 22),
          ));
          wordLeft += wordWidth + 8.0;
        }

        final parsedLine = ParsedTextLine(
          index: lineCounter++,
          text: line,
          boundingBox: Rect.fromLTWH(20, top, (wordLeft - 20).clamp(60.0, 340.0), 24),
          paragraphIndex: paragraphs.length,
          words: lineWords,
        );
        groupLines.add(parsedLine);
        top += 28.0;
      }

      final paragraphText = groupLines.map((l) => l.text).join(' ');
      paragraphs.add(ParsedParagraph(
        index: paragraphs.length,
        text: paragraphText,
        boundingBox: Rect.fromLTWH(
          20,
          groupLines.first.boundingBox.top,
          320,
          groupLines.last.boundingBox.bottom - groupLines.first.boundingBox.top,
        ),
        lines: groupLines,
      ));
    }

    return paragraphs;
  }

  static ParsedParagraph _createParagraphFromGroup(int paragraphIndex, List<ParsedTextLine> lines) {
    final paragraphText = lines.map((l) => l.text).join(' ');
    
    double minLeft = lines.first.boundingBox.left;
    double minTop = lines.first.boundingBox.top;
    double maxRight = lines.first.boundingBox.right;
    double maxBottom = lines.first.boundingBox.bottom;

    for (final line in lines) {
      if (line.boundingBox.left < minLeft) minLeft = line.boundingBox.left;
      if (line.boundingBox.top < minTop) minTop = line.boundingBox.top;
      if (line.boundingBox.right > maxRight) maxRight = line.boundingBox.right;
      if (line.boundingBox.bottom > maxBottom) maxBottom = line.boundingBox.bottom;
    }

    final updatedLines = lines.map((l) => ParsedTextLine(
      index: l.index,
      text: l.text,
      boundingBox: l.boundingBox,
      paragraphIndex: paragraphIndex,
      words: l.words,
    )).toList();

    return ParsedParagraph(
      index: paragraphIndex,
      text: paragraphText,
      boundingBox: Rect.fromLTRB(minLeft, minTop, maxRight, maxBottom),
      lines: updatedLines,
    );
  }
}
