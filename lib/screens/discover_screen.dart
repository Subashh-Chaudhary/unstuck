import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Placeholder screen for the Discover social feed.
///
/// The sharing feature will be implemented in a future release.
/// This screen is intentionally designed to feel intentional and exciting,
/// not abandoned.
class DiscoverScreen extends StatelessWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Icon
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            AppColors.accentGold.withValues(alpha: 0.25),
                            AppColors.accentGold.withValues(alpha: 0.04),
                          ],
                        ),
                        border: Border.all(
                          color: AppColors.accentGold.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.explore_outlined,
                        size: 36,
                        color: AppColors.accentGold,
                      ),
                    ),
                    const SizedBox(height: 28),

                    Text(
                      'Discover',
                      style: AppTypography.displayLarge.copyWith(
                        color: AppColors.primary,
                        fontSize: 36,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),

                    Text(
                      'A feed of heart-touching quotes\nshared by readers like you.',
                      style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.onSurfaceVariant,
                        fontWeight: FontWeight.w400,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 32),

                    // Preview cards (decorative)
                    _PreviewQuoteCard(
                      quote: '"The soul becomes dyed with the color of its thoughts."',
                      book: 'Meditations',
                      author: 'Marcus Aurelius',
                    ),
                    const SizedBox(height: 12),
                    _PreviewQuoteCard(
                      quote: '"A woman must have money and a room of her own if she is to write fiction."',
                      book: 'A Room of One\'s Own',
                      author: 'Virginia Woolf',
                    ),
                    const SizedBox(height: 32),

                    // Coming soon badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.accentGold.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'Coming soon — stay tuned',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 80), // nav bar clearance
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewQuoteCard extends StatelessWidget {
  const _PreviewQuoteCard({
    required this.quote,
    required this.book,
    required this.author,
  });
  final String quote;
  final String book;
  final String author;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: 0.45,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              quote,
              style: AppTypography.excerptItalic.copyWith(
                color: AppColors.onSurface,
                fontSize: 14,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '$book · $author',
              style: AppTypography.labelCaps.copyWith(
                color: AppColors.primaryFixedDim,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
