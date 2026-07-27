import 'package:flutter/material.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/app_typography.dart';
import 'theme/app_spacing.dart';

void main() {
  runApp(const UnstuckApp());
}

class UnstuckApp extends StatelessWidget {
  const UnstuckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Unstuck - Reading Companion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const ThemeShowcaseScreen(),
    );
  }
}

class ThemeShowcaseScreen extends StatefulWidget {
  const ThemeShowcaseScreen({super.key});

  @override
  State<ThemeShowcaseScreen> createState() => _ThemeShowcaseScreenState();
}

class _ThemeShowcaseScreenState extends State<ThemeShowcaseScreen> {
  final ScrollController _scrollController = ScrollController();
  double _scrollProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;
    if (maxScroll > 0) {
      setState(() {
        _scrollProgress = (currentScroll / maxScroll).clamp(0.0, 1.0);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Vertical Reading Line Indicator (Boutique Theme Signature Element)
          Positioned(
            left: 10,
            top: 0,
            bottom: 0,
            child: SizedBox(
              width: 2,
              child: Stack(
                children: [
                  Container(
                    color: AppColors.outlineVariant.withValues(alpha: 0.2),
                  ),
                  FractionallySizedBox(
                    heightFactor: _scrollProgress,
                    child: Container(
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Main Scrollable Area
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Custom Header
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 48, 16, 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Unstuck',
                            style: AppTypography.displayLarge.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHighest,
                              borderRadius: AppSpacing.borderRadiusFull,
                            ),
                            child: Text(
                              'BOUTIQUE THEME',
                              style: AppTypography.labelCaps.copyWith(
                                color: AppColors.accentGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Saved Scans & History',
                        style: AppTypography.headlineMedium.copyWith(
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                    ],
                  ),
                ),
              ),

              // Color Palette Tokens Grid
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 16, 20),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COLOR TOKENS',
                        style: AppTypography.labelCaps.copyWith(
                          color: AppColors.primaryFixedDim,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: const [
                          _ColorSwatch(
                              name: 'Background', color: AppColors.background),
                          _ColorSwatch(
                              name: 'Primary', color: AppColors.primary),
                          _ColorSwatch(
                              name: 'Primary Container',
                              color: AppColors.primaryContainer),
                          _ColorSwatch(
                              name: 'Accent Gold',
                              color: AppColors.accentGold),
                          _ColorSwatch(
                              name: 'Surface High',
                              color: AppColors.surfaceContainerHigh),
                          _ColorSwatch(
                              name: 'Surface Highest',
                              color: AppColors.surfaceContainerHighest),
                          _ColorSwatch(
                              name: 'Secondary', color: AppColors.secondary),
                          _ColorSwatch(
                              name: 'Tertiary', color: AppColors.tertiary),
                        ],
                      ),
                      const SizedBox(height: 32),
                      const Divider(),
                    ],
                  ),
                ),
              ),

              // Article Entries Showcase (Matching Boutique Screen Layout)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Text(
                      'SAVED READINGS & EXCERPTS',
                      style: AppTypography.labelCaps.copyWith(
                        color: AppColors.primaryFixedDim,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Entry 1: Playfair Display Excerpt + Analysis
                    const _ReadingCard(
                      date: '14 OCT 2023 · 09:30 AM',
                      bookTitle: 'The Great Gatsby',
                      excerpt:
                          '"In my younger and more vulnerable years my father gave me some advice that I\'ve been turning over in my mind ever since."',
                      analysis:
                          'The opening lines establish Nick Carraway\'s narrative voice—reflective, privileged, yet observational.',
                      tags: ['Narrative', 'Intro'],
                    ),
                    const SizedBox(height: 16),

                    // Entry 2: Meditations
                    const _ReadingCard(
                      date: '12 OCT 2023 · 11:45 PM',
                      bookTitle: 'Meditations',
                      excerpt:
                          '"The soul becomes dyed with the color of its thoughts."',
                      analysis:
                          'Marcus Aurelius emphasizes the internal transformation caused by persistent mental habits.',
                      tags: ['Stoicism', 'Soul'],
                    ),
                    const SizedBox(height: 16),

                    // Entry 3: Vocabulary Card
                    const _VocabularyCard(
                      date: '10 OCT 2023 · 04:20 PM',
                      bookTitle: 'Collected Essays',
                      word: 'Ephemeral',
                      phonetic: '/əˈfem(ə)rəl/ • Adjective',
                      definition:
                          'Lasting for a very short time. Originally used in a biological context for organisms with a one-day life cycle.',
                      tags: ['Linguistics'],
                    ),
                  ]),
                ),
              ),
            ],
          ),

          // Glassmorphic Floating Bottom Bar (Matching Prompt 2 Navigation)
          Positioned(
            left: 24,
            right: 24,
            bottom: 24,
            child: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 400),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer.withValues(alpha: 0.9),
                  borderRadius: AppSpacing.borderRadiusFull,
                  border: Border.all(color: AppColors.cardBorder),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black45,
                      blurRadius: 24,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _NavIconButton(
                      icon: Icons.auto_awesome,
                      label: 'Explain',
                      isActive: false,
                    ),
                    _NavIconButton(
                      icon: Icons.bookmark_border,
                      label: 'Saved',
                      isActive: false,
                    ),
                    Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.history,
                        color: AppColors.onPrimaryContainer,
                      ),
                    ),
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

class _ColorSwatch extends StatelessWidget {
  final String name;
  final Color color;

  const _ColorSwatch({required this.name, required this.color});

  @override
  Widget build(BuildContext context) {
    final isLight = color.computeLuminance() > 0.5;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Text(
        name,
        style: AppTypography.labelSmall.copyWith(
          color: isLight ? Colors.black87 : Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ReadingCard extends StatelessWidget {
  final String date;
  final String bookTitle;
  final String excerpt;
  final String analysis;
  final List<String> tags;

  const _ReadingCard({
    required this.date,
    required this.bookTitle,
    required this.excerpt,
    required this.analysis,
    required this.tags,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                date,
                style: AppTypography.labelCaps,
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHighest,
                  borderRadius: AppSpacing.borderRadiusFull,
                ),
                child: Text(
                  bookTitle,
                  style: AppTypography.headlineSmall.copyWith(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            excerpt,
            style: AppTypography.excerptItalic.copyWith(
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: AppColors.primaryContainer,
                  width: 2,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ANALYSIS',
                  style: AppTypography.labelCaps.copyWith(
                    color: AppColors.primaryFixedDim,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  analysis,
                  style: AppTypography.bodySans,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: tags
                    .map((tag) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerLowest,
                              borderRadius: AppSpacing.borderRadiusSm,
                            ),
                            child: Text(
                              tag.toUpperCase(),
                              style: AppTypography.labelCaps.copyWith(
                                fontSize: 10,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ))
                    .toList(),
              ),
              Icon(
                Icons.bookmark,
                size: 20,
                color: AppColors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VocabularyCard extends StatelessWidget {
  final String date;
  final String bookTitle;
  final String word;
  final String phonetic;
  final String definition;
  final List<String> tags;

  const _VocabularyCard({
    required this.date,
    required this.bookTitle,
    required this.word,
    required this.phonetic,
    required this.definition,
    required this.tags,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                date,
                style: AppTypography.labelCaps,
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHighest,
                  borderRadius: AppSpacing.borderRadiusFull,
                ),
                child: Text(
                  bookTitle,
                  style: AppTypography.headlineSmall.copyWith(
                    fontSize: 13,
                    fontStyle: FontStyle.italic,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            word,
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.primary,
              fontSize: 26,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            phonetic,
            style: AppTypography.labelMedium.copyWith(
              fontStyle: FontStyle.italic,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: AppColors.primaryContainer,
                  width: 2,
                ),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DEFINITION',
                  style: AppTypography.labelCaps.copyWith(
                    color: AppColors.primaryFixedDim,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  definition,
                  style: AppTypography.bodySans,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: tags
                    .map((tag) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerLowest,
                            borderRadius: AppSpacing.borderRadiusSm,
                          ),
                          child: Text(
                            tag.toUpperCase(),
                            style: AppTypography.labelCaps.copyWith(
                              fontSize: 10,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ))
                    .toList(),
              ),
              Icon(
                Icons.bookmark_border,
                size: 20,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavIconButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;

  const _NavIconButton({
    required this.icon,
    required this.label,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.primary : AppColors.onSurfaceVariant;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            fontSize: 11,
            color: color,
          ),
        ),
      ],
    );
  }
}
