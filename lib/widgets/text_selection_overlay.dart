import 'package:flutter/material.dart';
import '../models/scanned_passage.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Single continuous document page viewer that renders all scanned paragraphs at once.
/// Allows tapping any paragraph or phrase to mark it as the stuck phrase, while auto-highlighting
/// surrounding preceding and following context paragraphs directly in the unified text flow.
class ScannedTextSelectionOverlay extends StatelessWidget {
  final ScannedPassageSelection selection;
  final Function(int paragraphIndex, Set<int> selectedLineIndices, String targetPhrase) onSelectionChanged;

  const ScannedTextSelectionOverlay({
    super.key,
    required this.selection,
    required this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 720),
          decoration: BoxDecoration(
            color: const Color(0xFF141417),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.cardBorder.withValues(alpha: 0.7),
              width: 1,
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black87,
                blurRadius: 20,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Page Header Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  border: Border(
                    bottom: BorderSide(
                      color: AppColors.cardBorder.withValues(alpha: 0.4),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.menu_book_rounded,
                            size: 16,
                            color: AppColors.accentGold,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'SCANNED PAGE DOCUMENT',
                              style: AppTypography.labelCaps.copyWith(
                                fontSize: 10.5,
                                color: AppColors.accentGold,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${selection.allParagraphs.length} PARAGRAPHS',
                      style: AppTypography.labelCaps.copyWith(
                        fontSize: 9.5,
                        color: AppColors.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),

              // Continuous Scanned Document View
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int i = 0; i < selection.allParagraphs.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      _buildParagraphItem(context, selection.allParagraphs[i]),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildParagraphItem(BuildContext context, ParsedParagraph paragraph) {
    final isTarget = paragraph.index == selection.targetParagraphIndex;
    final isContextBefore = selection.targetParagraphIndex > 0 &&
        paragraph.index >= (selection.targetParagraphIndex - selection.contextBeforeCount) &&
        paragraph.index < selection.targetParagraphIndex;
    final isContextAfter = paragraph.index > selection.targetParagraphIndex &&
        paragraph.index <= (selection.targetParagraphIndex + selection.contextAfterCount);
    final isContext = isContextBefore || isContextAfter;

    return InkWell(
      onTap: () {
        onSelectionChanged(
          paragraph.index,
          paragraph.lines.map((l) => l.index).toSet(),
          paragraph.text,
        );
      },
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isTarget
              ? AppColors.accentGold.withValues(alpha: 0.18)
              : isContext
                  ? Colors.tealAccent.withValues(alpha: 0.08)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isTarget
                ? AppColors.accentGold
                : isContext
                    ? Colors.tealAccent.withValues(alpha: 0.5)
                    : Colors.transparent,
            width: isTarget ? 1.8 : (isContext ? 1.2 : 0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Tag Header
            if (isTarget || isContext)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: isTarget
                            ? AppColors.accentGold
                            : Colors.tealAccent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isTarget
                            ? '★ STUCK PHRASE'
                            : isContextBefore
                                ? '▲ PRECEDING CONTEXT'
                                : '▼ FOLLOWING CONTEXT',
                        style: AppTypography.labelCaps.copyWith(
                          fontSize: 9.0,
                          fontWeight: FontWeight.bold,
                          color: isTarget ? Colors.black : Colors.tealAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Paragraph Body Text rendered naturally
            Text(
              paragraph.text,
              style: AppTypography.bodyMedium.copyWith(
                color: isTarget
                    ? Colors.white
                    : isContext
                        ? AppColors.primary.withValues(alpha: 0.95)
                        : AppColors.onSurfaceVariant.withValues(alpha: 0.65),
                height: 1.55,
                fontWeight: isTarget ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
