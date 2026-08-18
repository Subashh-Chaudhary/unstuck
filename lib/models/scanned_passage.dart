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

  /// Computes preceding context paragraphs up to [contextBeforeCount].
  String get contextBefore {
    if (targetParagraphIndex <= 0 || contextBeforeCount <= 0) return '';
    final startIndex = (targetParagraphIndex - contextBeforeCount).clamp(0, allParagraphs.length);
    final precedingParagraphs = allParagraphs.sublist(startIndex, targetParagraphIndex);
    return precedingParagraphs.map((p) => p.text.trim()).where((t) => t.isNotEmpty).join('\n\n');
  }

  /// Computes following context paragraphs up to [contextAfterCount].
  String get contextAfter {
    if (targetParagraphIndex >= allParagraphs.length - 1 || contextAfterCount <= 0) return '';
    final startIndex = targetParagraphIndex + 1;
    final endIndex = (targetParagraphIndex + 1 + contextAfterCount).clamp(0, allParagraphs.length);
    final followingParagraphs = allParagraphs.sublist(startIndex, endIndex);
    return followingParagraphs.map((p) => p.text.trim()).where((t) => t.isNotEmpty).join('\n\n');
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

    buffer.writeln('[TARGET PHRASE]');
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
