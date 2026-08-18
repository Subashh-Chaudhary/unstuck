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
    // Flatten all phrases across document to assign global phrase indices
    final allDocPhrases = <_DocPhrase>[];
    for (int pIdx = 0; pIdx < selection.allParagraphs.length; pIdx++) {
      final p = selection.allParagraphs[pIdx];
      final extracted = _extractPhrases(p.text);
      for (int i = 0; i < extracted.length; i++) {
        allDocPhrases.add(_DocPhrase(
          paragraphIndex: pIdx,
          phraseIndexInParagraph: i,
          globalIndex: allDocPhrases.length,
          text: extracted[i],
        ));
      }
    }

    // Find target global indices
    int firstTargetGlobalIdx = -1;
    int lastTargetGlobalIdx = -1;
    if (selection.targetPhrase.isNotEmpty) {
      for (int i = 0; i < allDocPhrases.length; i++) {
        if (selection.targetPhrase == allDocPhrases[i].text ||
            selection.targetPhrase.contains(allDocPhrases[i].text)) {
          if (firstTargetGlobalIdx == -1) firstTargetGlobalIdx = i;
          lastTargetGlobalIdx = i;
        }
      }
    }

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
                _buildParagraph(
                  context: context,
                  paragraph: selection.allParagraphs[i],
                  allDocPhrases: allDocPhrases,
                  firstTargetGlobalIdx: firstTargetGlobalIdx,
                  lastTargetGlobalIdx: lastTargetGlobalIdx,
                ),
              ],
              const SizedBox(height: 140), // Bottom padding for floating glass dock
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildParagraph({
    required BuildContext context,
    required ParsedParagraph paragraph,
    required List<_DocPhrase> allDocPhrases,
    required int firstTargetGlobalIdx,
    required int lastTargetGlobalIdx,
  }) {
    final paragraphPhrases = allDocPhrases.where((dp) => dp.paragraphIndex == paragraph.index).toList();
    final hasTargetInParagraph = paragraphPhrases.any((dp) =>
        firstTargetGlobalIdx != -1 &&
        dp.globalIndex >= firstTargetGlobalIdx &&
        dp.globalIndex <= lastTargetGlobalIdx);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Vertical Accent Line - VISIBLE ONLY WHEN PHRASE IS SELECTED IN THIS PARAGRAPH
          if (hasTargetInParagraph) ...[
            Container(
              width: 3.0,
              decoration: BoxDecoration(
                color: AppColors.accentGold,
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
            const SizedBox(width: 10.0),
          ],

          // Paragraph Phrases
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  children: paragraphPhrases.map((docPhrase) {
                    final gIdx = docPhrase.globalIndex;

                    final isPhraseSelected = firstTargetGlobalIdx != -1 &&
                        gIdx >= firstTargetGlobalIdx &&
                        gIdx <= lastTargetGlobalIdx;

                    final isPrecedingContext = firstTargetGlobalIdx != -1 &&
                        selection.contextBeforeCount > 0 &&
                        gIdx >= (firstTargetGlobalIdx - selection.contextBeforeCount) &&
                        gIdx < firstTargetGlobalIdx;

                    final isFollowingContext = lastTargetGlobalIdx != -1 &&
                        selection.contextAfterCount > 0 &&
                        gIdx > lastTargetGlobalIdx &&
                        gIdx <= (lastTargetGlobalIdx + selection.contextAfterCount);

                    final isContext = isPrecedingContext || isFollowingContext;

                    return InkWell(
                      onTap: () {
                        if (!isPhraseSelected) {
                          onSelectionChanged(
                            paragraph.index,
                            {docPhrase.phraseIndexInParagraph},
                            docPhrase.text,
                          );
                        } else {
                          final currentSelectedIndices = Set<int>.from(selection.selectedLineIndices);
                          if (currentSelectedIndices.contains(docPhrase.phraseIndexInParagraph) &&
                              currentSelectedIndices.length > 1) {
                            currentSelectedIndices.remove(docPhrase.phraseIndexInParagraph);
                          } else {
                            currentSelectedIndices.add(docPhrase.phraseIndexInParagraph);
                          }

                          final combinedText = paragraphPhrases
                              .where((dp) => currentSelectedIndices.contains(dp.phraseIndexInParagraph))
                              .map((dp) => dp.text)
                              .join(' ');

                          onSelectionChanged(
                            paragraph.index,
                            currentSelectedIndices,
                            combinedText.isNotEmpty ? combinedText : docPhrase.text,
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
                              : isContext
                                  ? Colors.white.withValues(alpha: 0.06) // Subtle dim context BG
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${docPhrase.text} ',
                          style: AppTypography.bodyMedium.copyWith(
                            fontSize: 17.5,
                            height: 1.6,
                            color: isPhraseSelected
                                ? Colors.white
                                : isContext
                                    ? Colors.white.withValues(alpha: 0.75) // Active phrase context text
                                    : Colors.white.withValues(alpha: 0.25), // Dimmed excluded phrase
                            fontWeight: isPhraseSelected ? FontWeight.w600 : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocPhrase {
  final int paragraphIndex;
  final int phraseIndexInParagraph;
  final int globalIndex;
  final String text;

  const _DocPhrase({
    required this.paragraphIndex,
    required this.phraseIndexInParagraph,
    required this.globalIndex,
    required this.text,
  });
}
