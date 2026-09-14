import 'dart:ui';

/// Represents an individual recognized word element with its bounding box coordinates.
class ParsedWord {
  final String text;
  final Rect boundingBox;

  const ParsedWord({
    required this.text,
    required this.boundingBox,
  });

  Map<String, dynamic> toJson() => {
        'text': text,
        'boundingBox': {
          'left': boundingBox.left,
          'top': boundingBox.top,
          'right': boundingBox.right,
          'bottom': boundingBox.bottom,
        },
      };
}

/// Represents an individual recognized line of text with its bounding box coordinates.
class ParsedTextLine {
  final int index;
  final String text;
  final Rect boundingBox;
  final int paragraphIndex;
  final List<ParsedWord> words;

  const ParsedTextLine({
    required this.index,
    required this.text,
    required this.boundingBox,
    required this.paragraphIndex,
    this.words = const [],
  });

  Map<String, dynamic> toJson() => {
        'index': index,
        'text': text,
        'boundingBox': {
          'left': boundingBox.left,
          'top': boundingBox.top,
          'right': boundingBox.right,
          'bottom': boundingBox.bottom,
        },
        'paragraphIndex': paragraphIndex,
        'words': words.map((w) => w.toJson()).toList(),
      };
}

/// Represents a clustered paragraph block containing one or more lines.
class ParsedParagraph {
  final int index;
  final String text;
  final Rect boundingBox;
  final List<ParsedTextLine> lines;

  const ParsedParagraph({
    required this.index,
    required this.text,
    required this.boundingBox,
    required this.lines,
  });
}

/// Structured container holding the user's target selection alongside surrounding context.
class ScannedPassageSelection {
  final String imagePath;
  final String fullPageText;
  final List<ParsedParagraph> allParagraphs;
  
  // Selection state
  final String targetPhrase;
  final int targetParagraphIndex;
  final Set<int> selectedLineIndices;
  final int contextBeforeCount; // Number of preceding paragraphs
  final int contextAfterCount;  // Number of following paragraphs

  const ScannedPassageSelection({
    required this.imagePath,
    required this.fullPageText,
    required this.allParagraphs,
    required this.targetPhrase,
    required this.targetParagraphIndex,
    required this.selectedLineIndices,
    this.contextBeforeCount = 2,
    this.contextAfterCount = 2,
  });

  /// Returns true if no text or paragraphs were scanned.
  bool get isEmpty => allParagraphs.isEmpty || fullPageText.trim().isEmpty;

  /// Returns true if text was successfully scanned.
  bool get isNotEmpty => !isEmpty;

  /// Extracts all phrases/sentences across the document.
  List<String> get allPhrases {
    final phrases = <String>[];
    final phraseRegex = RegExp(r'[^.!?;]+[.!?;]*');
    for (final p in allParagraphs) {
      final matches = phraseRegex.allMatches(p.text);
      for (final match in matches) {
        final text = match.group(0)?.trim() ?? '';
        if (text.isNotEmpty) phrases.add(text);
      }
    }
    return phrases.isNotEmpty ? phrases : [fullPageText.trim()];
  }

  /// Computes preceding phrase context up to [contextBeforeCount] phrases.
  String get contextBefore {
    if (contextBeforeCount <= 0 || targetPhrase.isEmpty) return '';
    final phrases = allPhrases;
    // Normalise both sides to make matching robust against OCR whitespace /
    // punctuation differences that would cause exact equality to fail.
    final normalizedTarget = targetPhrase.trim().toLowerCase();
    int firstIdx = -1;
    for (int i = 0; i < phrases.length; i++) {
      final normalizedPhrase = phrases[i].trim().toLowerCase();
      if (normalizedPhrase == normalizedTarget ||
          normalizedTarget.contains(normalizedPhrase) ||
          normalizedPhrase.contains(normalizedTarget)) {
        firstIdx = i;
        break;
      }
    }
    if (firstIdx <= 0) return '';
    final start = (firstIdx - contextBeforeCount).clamp(0, phrases.length);
    return phrases.sublist(start, firstIdx).join(' ');
  }

  /// Computes following phrase context up to [contextAfterCount] phrases.
  String get contextAfter {
    if (contextAfterCount <= 0 || targetPhrase.isEmpty) return '';
    final phrases = allPhrases;
    final normalizedTarget = targetPhrase.trim().toLowerCase();
    int lastIdx = -1;
    for (int i = phrases.length - 1; i >= 0; i--) {
      final normalizedPhrase = phrases[i].trim().toLowerCase();
      if (normalizedPhrase == normalizedTarget ||
          normalizedTarget.contains(normalizedPhrase) ||
          normalizedPhrase.contains(normalizedTarget)) {
        lastIdx = i;
        break;
      }
    }
    if (lastIdx < 0 || lastIdx >= phrases.length - 1) return '';
    final start = lastIdx + 1;
    final end = (lastIdx + 1 + contextAfterCount).clamp(0, phrases.length);
    return phrases.sublist(start, end).join(' ');
  }

  /// Full combined text with target phrase clearly demarcated.
  String get fullContextBlock {
    final buffer = StringBuffer();
    final before = contextBefore;
    final after = contextAfter;

    if (before.isNotEmpty) {
      buffer.writeln('[PRECEDING CONTEXT]');
      buffer.writeln(before);
      buffer.writeln();
    }

    buffer.writeln('[TARGET STUCK PHRASE]');
    buffer.writeln(targetPhrase);
    buffer.writeln();

    if (after.isNotEmpty) {
      buffer.writeln('[FOLLOWING CONTEXT]');
      buffer.writeln(after);
    }

    return buffer.toString().trim();
  }

  /// Calculates smart context counts adhering to default 2 context per direction:
  /// - up to 2 preceding paragraphs.
  /// - up to 2 following paragraphs.
  /// - If total paragraphs <= 1, return (0, 0).
  static (int before, int after) computeSmartContextCounts(int targetIdx, int totalParagraphs) {
    if (targetIdx < 0 || totalParagraphs <= 1) {
      return (0, 0);
    }
    final numPreceding = targetIdx;
    final numFollowing = (totalParagraphs - 1) - targetIdx;

    return (numPreceding.clamp(0, 2), numFollowing.clamp(0, 2));
  }

  /// Creates a copy with updated parameters.
  ScannedPassageSelection copyWith({
    String? targetPhrase,
    int? targetParagraphIndex,
    Set<int>? selectedLineIndices,
    int? contextBeforeCount,
    int? contextAfterCount,
  }) {
    return ScannedPassageSelection(
      imagePath: imagePath,
      fullPageText: fullPageText,
      allParagraphs: allParagraphs,
      targetPhrase: targetPhrase ?? this.targetPhrase,
      targetParagraphIndex: targetParagraphIndex ?? this.targetParagraphIndex,
      selectedLineIndices: selectedLineIndices ?? this.selectedLineIndices,
      contextBeforeCount: contextBeforeCount ?? this.contextBeforeCount,
      contextAfterCount: contextAfterCount ?? this.contextAfterCount,
    );
  }
}
