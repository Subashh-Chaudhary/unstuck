import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';
import '../models/reading_entry.dart';
import '../widgets/auth_profile_button.dart';


class ExplanationSheet extends StatelessWidget {
  final ReadingEntry entry;
  final VoidCallback? onSaveToggle;
  final VoidCallback? onClose;

  const ExplanationSheet({
    super.key,
    required this.entry,
    this.onSaveToggle,
    this.onClose,
  });

  static void show(BuildContext context, ReadingEntry entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ExplanationSheet(
        entry: entry,
        onClose: () => Navigator.pop(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 900;
    final isModal = onClose != null;

    return Scaffold(
      backgroundColor: isModal ? Colors.transparent : theme.scaffoldBackgroundColor,
      body: Container(
        width: double.infinity,
        height: isModal ? null : double.infinity,
        constraints: isModal
            ? BoxConstraints(
                maxHeight: size.height * 0.88,
                maxWidth: isDesktop ? 680 : double.infinity,
              )
            : null,
        margin: isModal && isDesktop ? const EdgeInsets.all(24) : EdgeInsets.zero,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: isModal
              ? (isDesktop
                  ? AppSpacing.borderRadiusXl
                  : const BorderRadius.vertical(top: Radius.circular(24)))
              : BorderRadius.zero,
          border: isModal ? Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)) : null,
          boxShadow: isModal
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 32,
                    offset: const Offset(0, -4),
                  )
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle for Modal Bottom Sheet
            if (isModal)
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outlineVariant,
                    borderRadius: AppSpacing.borderRadiusFull,
                  ),
                ),
              ),

            // Top Header Bar
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                isModal ? 8 : MediaQuery.of(context).padding.top + 24,
                24,
                16,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.accentGold.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.auto_awesome,
                          color: AppColors.accentGold,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'AI EXPLANATION',
                        style: AppTypography.labelCaps.copyWith(
                          color: AppColors.accentGold,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (isModal)
                    IconButton(
                      onPressed: onClose,
                      icon: const Icon(Icons.close, size: 20),
                      color: colorScheme.onSurfaceVariant,
                    )
                  else
                    const AuthProfileButton(),
                ],
              ),
            ),


            const Divider(),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  24,
                  20,
                  24,
                  isModal ? 24 : 120, // Extra scroll space for floating nav bar in tab view
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Book & Chapter Subtitle
                    Text(
                      '${entry.chapter ?? "Passage Analysis"} • ${entry.author}',
                      style: AppTypography.labelCaps.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      entry.bookTitle,
                      style: AppTypography.headlineMedium.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Scanned Passage Card with Champagne Gold Border
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: AppSpacing.borderRadiusLg,
                        border: Border(
                          left: BorderSide(
                            color: colorScheme.primaryContainer,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SCANNED EXCERPT',
                            style: AppTypography.labelCaps.copyWith(
                              fontSize: 10,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            entry.content,
                            style: AppTypography.excerptItalic.copyWith(
                              fontSize: 18,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Plain English Meaning Section
                    Text(
                      'PLAIN ENGLISH MEANING',
                      style: AppTypography.labelCaps.copyWith(
                        color: colorScheme.primary,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      entry.plainEnglishMeaning ??
                          'This passage explores the fundamental connection between repeated thoughts and inner character.',
                      style: AppTypography.bodyAi.copyWith(
                        fontSize: 16,
                        color: colorScheme.onSurface,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Critical Analysis Breakdown
                    Text(
                      'CRITICAL ANALYSIS',
                      style: AppTypography.labelCaps.copyWith(
                        color: colorScheme.primary,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      entry.analysis,
                      style: AppTypography.bodySans.copyWith(
                        color: colorScheme.onSurface,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Tags Row
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: entry.tags
                          .map(
                            (tag) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHigh,
                                borderRadius: AppSpacing.borderRadiusSm,
                                border: Border.all(
                                    color: colorScheme.outlineVariant
                                        .withValues(alpha: 0.3)),
                              ),
                              child: Text(
                                '# $tag',
                                style: AppTypography.labelCaps.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 32),

                    // Action Buttons Footer
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: onSaveToggle,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.primaryContainer,
                              foregroundColor: colorScheme.onPrimaryContainer,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppSpacing.borderRadiusFull,
                              ),
                            ),
                            icon: Icon(
                              entry.isBookmarked
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              size: 18,
                            ),
                            label: Text(
                              entry.isBookmarked
                                  ? 'SAVED TO LOG'
                                  : 'SAVE EXCERPT',
                              style: AppTypography.labelCaps.copyWith(
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Excerpt copied to clipboard'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                            icon: const Icon(Icons.share, size: 18),
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
