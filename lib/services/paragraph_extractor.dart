import 'dart:ui';
import '../models/scanned_passage.dart';

/// Service responsible for spatial grouping of text lines into coherent paragraphs.
///
/// Design principles:
/// - Uses an **adaptive** paragraph-break gap threshold derived from the median
///   line height of the page, so the algorithm works correctly across varying
///   font sizes (headings mixed with body text, footnotes, captions, etc.).
/// - Handles end-of-line hyphenation by joining the broken word across lines.
/// - Strips noise lines (lone punctuation, single stray characters) before
///   clustering to avoid phantom single-word paragraphs.
class ParagraphExtractor {
  // ---------------------------------------------------------------------------
  // Tuneable constants
  // ---------------------------------------------------------------------------

  /// Gap (as a multiple of the *median* line height on the page) that triggers
  /// a paragraph break. Real inter-paragraph gaps are typically ≥ 1.8× the
  /// line height; normal leading between body lines is 1.1–1.4×. 1.6× gives
  /// a comfortable margin between the two regimes.
  static const double _paragraphGapMultiple = 1.6;

  /// Lines whose bounding-box height is below this fraction of the page median
  /// are treated as noise (stray punctuation, hairline artifacts) and dropped.
  static const double _minLineHeightFraction = 0.35;

  /// Lines with fewer than this many non-whitespace characters are dropped
  /// as noise (single stray letters, bare punctuation fragments, etc.).
  static const int _minLineLengthChars = 2;

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Clusters spatially-sorted [rawLines] into structured [ParsedParagraph] objects.
  ///
  /// The caller (usually [OcrService]) is responsible for delivering lines in
  /// reading order, but this method re-sorts defensively as a safety net.
  static List<ParsedParagraph> clusterLinesIntoParagraphs(
      List<ParsedTextLine> rawLines) {
    if (rawLines.isEmpty) return [];

    // 1. Defensive sort — top-to-bottom, left-to-right.
    //    15 px Y-band tolerance handles natural camera-scan skew.
    final sortedLines = List<ParsedTextLine>.from(rawLines)
      ..sort((a, b) {
        final yDiff = a.boundingBox.top.compareTo(b.boundingBox.top);
        if (yDiff.abs() > 15) return yDiff;
        return a.boundingBox.left.compareTo(b.boundingBox.left);
      });

    // 2. Compute the page-wide median line height for adaptive thresholds.
    final medianHeight = _medianLineHeight(sortedLines);

    // 3. Filter noise lines.
    final cleanLines = sortedLines.where((line) {
      final trimmed = line.text.trim();
      if (trimmed.length < _minLineLengthChars) return false;
      final h = line.boundingBox.height > 0 ? line.boundingBox.height : medianHeight;
      return h >= medianHeight * _minLineHeightFraction;
    }).toList();

    if (cleanLines.isEmpty) return [];

    // 4. Cluster with an adaptive gap threshold.
    final paragraphs = <ParsedParagraph>[];
    List<ParsedTextLine> currentGroup = [cleanLines.first];

    for (int i = 1; i < cleanLines.length; i++) {
      final prevLine = cleanLines[i - 1];
      final currLine = cleanLines[i];

      final prevHeight =
          prevLine.boundingBox.height > 0 ? prevLine.boundingBox.height : medianHeight;
      final verticalGap = currLine.boundingBox.top - prevLine.boundingBox.bottom;

      // Use the larger of per-line height vs. median so that big headings don't
      // accidentally merge with the body text directly below them.
      final refHeight = prevHeight > medianHeight ? prevHeight : medianHeight;

      if (verticalGap > refHeight * _paragraphGapMultiple ||
          verticalGap < -prevHeight * 0.3) {
        paragraphs.add(_createParagraphFromGroup(paragraphs.length, currentGroup));
        currentGroup = [currLine];
      } else {
        currentGroup.add(currLine);
      }
    }

    if (currentGroup.isNotEmpty) {
      paragraphs.add(_createParagraphFromGroup(paragraphs.length, currentGroup));
    }

    // 5. Drop post-cluster noise paragraphs (e.g., a sole stray character that
    //    survived the per-line filter by being wide enough).
    return paragraphs
        .where((p) => p.text.trim().length >= _minLineLengthChars)
        .toList();
  }

  /// Parses a raw multi-paragraph string (separated by blank lines) into
  /// structured [ParsedParagraph] objects with synthesized bounding boxes.
  ///
  /// Used when real bounding boxes are unavailable (manually-entered text,
  /// test fixtures, AI-generated content, etc.).
  static List<ParsedParagraph> parseRawText(String fullText) {
    final rawBlocks = fullText.split(RegExp(r'\n\s*\n+'));
    final paragraphs = <ParsedParagraph>[];
    int lineCounter = 0;

    const double lineHeight = 24.0;
    const double lineSpacing = 30.0; // line height + inter-line leading
    const double paragraphGap = 16.0;
    double globalTop = 0.0;

    for (int pIdx = 0; pIdx < rawBlocks.length; pIdx++) {
      final blockStr = rawBlocks[pIdx].trim();
      if (blockStr.isEmpty) continue;

      final linesStr = blockStr
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      final groupLines = <ParsedTextLine>[];

      for (final lineText in linesStr) {
        final wordsStr = lineText.split(RegExp(r'\s+'));
        final lineWords = <ParsedWord>[];
        double wordLeft = 20.0;
        const double avgCharWidth = 7.5;

        for (final w in wordsStr) {
          final wordWidth = (w.length * avgCharWidth).clamp(20.0, 180.0);
          lineWords.add(ParsedWord(
            text: w,
            boundingBox: Rect.fromLTWH(wordLeft, globalTop, wordWidth, lineHeight),
          ));
          wordLeft += wordWidth + 8.0;
        }

        groupLines.add(ParsedTextLine(
          index: lineCounter++,
          text: lineText,
          boundingBox: Rect.fromLTWH(
            20,
            globalTop,
            (wordLeft - 20).clamp(60.0, 340.0),
            lineHeight,
          ),
          paragraphIndex: paragraphs.length,
          words: lineWords,
        ));
        globalTop += lineSpacing;
      }

      final paragraphText =
          _joinLines(groupLines.map((l) => l.text).toList());
      paragraphs.add(ParsedParagraph(
        index: paragraphs.length,
        text: paragraphText,
        boundingBox: Rect.fromLTWH(
          20,
          groupLines.first.boundingBox.top,
          320,
          groupLines.last.boundingBox.bottom -
              groupLines.first.boundingBox.top,
        ),
        lines: groupLines,
      ));

      globalTop += paragraphGap;
    }

    return paragraphs;
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Computes the median line height across [lines].
  ///
  /// The median is more robust than the mean when a page mixes body text with
  /// large headings or small footnotes at very different font sizes.
  static double _medianLineHeight(List<ParsedTextLine> lines) {
    if (lines.isEmpty) return 16.0;
    final heights = lines
        .map((l) => l.boundingBox.height)
        .where((h) => h > 0)
        .toList()
      ..sort();
    if (heights.isEmpty) return 16.0;
    final mid = heights.length ~/ 2;
    return heights.length.isOdd
        ? heights[mid]
        : (heights[mid - 1] + heights[mid]) / 2.0;
  }

  /// Joins line strings into a clean paragraph text.
  ///
  /// Handles end-of-line hyphenation: if the previous line ended with `-`,
  /// the hyphen is removed and the next word is concatenated directly
  /// (e.g., `"hyphen-"` + `"ated"` → `"hyphenated"`).
  static String _joinLines(List<String> lines) {
    if (lines.isEmpty) return '';
    final buffer = StringBuffer();
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      if (i > 0) {
        final current = buffer.toString();
        if (current.endsWith('-')) {
          // Strip the trailing hyphen and join without space.
          buffer.clear();
          buffer.write(current.substring(0, current.length - 1));
        } else {
          buffer.write(' ');
        }
      }
      buffer.write(line);
    }
    return buffer.toString().replaceAll(RegExp(r'  +'), ' ').trim();
  }

  /// Builds a [ParsedParagraph] from a group of lines, computing the union
  /// bounding box and joining line text with hyphenation awareness.
  static ParsedParagraph _createParagraphFromGroup(
      int paragraphIndex, List<ParsedTextLine> lines) {
    final paragraphText = _joinLines(lines.map((l) => l.text).toList());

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

    final updatedLines = lines
        .map((l) => ParsedTextLine(
              index: l.index,
              text: l.text,
              boundingBox: l.boundingBox,
              paragraphIndex: paragraphIndex,
              words: l.words,
            ))
        .toList();

    return ParsedParagraph(
      index: paragraphIndex,
      text: paragraphText,
      boundingBox: Rect.fromLTRB(minLeft, minTop, maxRight, maxBottom),
      lines: updatedLines,
    );
  }
}
