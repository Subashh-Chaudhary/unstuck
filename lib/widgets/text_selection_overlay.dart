import 'package:flutter/material.dart';
import '../models/scanned_passage.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Minimalist Apple Books / Kindle-style document reader viewer.
/// Renders text broken down into semantic phrases/sentences.
/// Vertical gold accent line appears ONLY when a phrase/paragraph is actively selected.
class ScannedTextSelectionOverlay extends StatelessWidget {
  final ScannedPassageSelection selection;
  final Function(int paragraphIndex, Set<int> selectedLineIndices, String targetPhrase) onSelectionChanged;

  const ScannedTextSelectionOverlay({
    super.key,
    required this.selection,
    required this.onSelectionChanged,
  });

  /// Extracts semantic phrases/sentences from a paragraph using punctuation rules.
  List<String> _extractPhrases(String paragraphText) {
    final RegExp phraseRegex = RegExp(r'[^.!?;]+[.!?;]*');
    final matches = phraseRegex.allMatches(paragraphText);
    final phrases = <String>[];
    for (final match in matches) {
      final text = match.group(0)?.trim() ?? '';
      if (text.isNotEmpty) {
        phrases.add(text);
      }
    }
    return phrases.isNotEmpty ? phrases : [paragraphText.trim()];
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < selection.allParagraphs.length; i++) ...[
                if (i > 0) const SizedBox(height: 18),
                _buildMinimalParagraph(context, selection.allParagraphs[i]),
              ],
              const SizedBox(height: 140), // Bottom padding for floating glass dock
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMinimalParagraph(BuildContext context, ParsedParagraph paragraph) {
    final isTarget = selection.targetParagraphIndex != -1 && paragraph.index == selection.targetParagraphIndex;

    final isContextBefore = selection.targetParagraphIndex != -1 &&
        selection.contextBeforeCount > 0 &&
        paragraph.index >= (selection.targetParagraphIndex - selection.contextBeforeCount) &&
        paragraph.index < selection.targetParagraphIndex;

    final isContextAfter = selection.targetParagraphIndex != -1 &&
        selection.contextAfterCount > 0 &&
        paragraph.index > selection.targetParagraphIndex &&
        paragraph.index <= (selection.targetParagraphIndex + selection.contextAfterCount);

    final isContext = isContextBefore || isContextAfter;

    final phrases = _extractPhrases(paragraph.text);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vertical Accent Line - VISIBLE ONLY WHEN PHRASE IS SELECTED (isTarget == true)
          if (isTarget) ...[
            Container(
              width: 3.0,
              decoration: BoxDecoration(
                color: AppColors.accentGold,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
            const SizedBox(width: 10.0),
          ],

          // Paragraph Phrase Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  children: List.generate(phrases.length, (pIdx) {
                    final phraseText = phrases[pIdx];

                    final isPhraseSelected = isTarget &&
                        (selection.targetPhrase == phraseText ||
                            selection.targetPhrase.contains(phraseText) ||
                            selection.selectedLineIndices.contains(pIdx));

                    return InkWell(
                      onTap: () {
                        if (!isTarget) {
                          onSelectionChanged(
                            paragraph.index,
                            {pIdx},
                            phraseText,
                          );
                        } else {
                          final currentSelectedIndices = Set<int>.from(selection.selectedLineIndices);
                          if (currentSelectedIndices.contains(pIdx) && currentSelectedIndices.length > 1) {
                            currentSelectedIndices.remove(pIdx);
                          } else {
                            currentSelectedIndices.add(pIdx);
                          }

                          final combinedText = List.generate(phrases.length, (i) => i)
                              .where((i) => currentSelectedIndices.contains(i))
                              .map((i) => phrases[i])
                              .join(' ');

                          onSelectionChanged(
                            paragraph.index,
                            currentSelectedIndices,
                            combinedText.isNotEmpty ? combinedText : phraseText,
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(4),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                        decoration: BoxDecoration(
                          color: isPhraseSelected
                              ? AppColors.accentGold.withValues(alpha: 0.22)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '$phraseText ',
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 17.5,
                            height: 1.6,
                            color: isPhraseSelected
                                ? Colors.white
                                : isTarget
                                    ? AppColors.primary
                                    : isContext
                                        ? Colors.white.withValues(alpha: 0.75) // Active attached context
                                        : Colors.white.withValues(alpha: 0.22), // Excluded context (dimmed)
                            fontWeight: isPhraseSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
