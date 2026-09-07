import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';
import '../models/reading_entry.dart';
import '../widgets/auth_profile_button.dart';
import 'explanation_sheet.dart';


class SavedHistoryScreen extends StatefulWidget {
  final List<ReadingEntry> entries;
  final Function(ReadingEntry entry) onEntryTapped;
  final Function(ReadingEntry entry) onBookmarkToggled;

  const SavedHistoryScreen({
    super.key,
    required this.entries,
    required this.onEntryTapped,
    required this.onBookmarkToggled,
  });

  @override
  State<SavedHistoryScreen> createState() => _SavedHistoryScreenState();
}

class _SavedHistoryScreenState extends State<SavedHistoryScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  double _scrollProgress = 0.0;
  String _selectedCategory = 'All';
  String _searchQuery = '';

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
    _searchController.dispose();
    super.dispose();
  }

  List<ReadingEntry> get _filteredEntries {
    return widget.entries.where((entry) {
      // Category filter
      if (_selectedCategory == 'Quotes' && entry.type != EntryType.quote) {
        return false;
      }
      if (_selectedCategory == 'Vocabulary' && entry.type != EntryType.vocabulary) {
        return false;
      }
      if (_selectedCategory == 'Notes' && entry.type != EntryType.note) {
        return false;
      }

      // Search query filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final titleMatch = entry.bookTitle.toLowerCase().contains(query);
        final contentMatch = entry.content.toLowerCase().contains(query);
        final authorMatch = entry.author.toLowerCase().contains(query);
        final wordMatch = entry.word?.toLowerCase().contains(query) ?? false;
        return titleMatch || contentMatch || authorMatch || wordMatch;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredEntries;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Vertical Reading Line Indicator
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
                          Row(
                            children: [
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
                              const SizedBox(width: 8),
                              const AuthProfileButton(),
                            ],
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
                      const SizedBox(height: 20),

                      // Search Bar
                      TextField(
                        controller: _searchController,
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val;
                          });
                        },
                        style: AppTypography.bodySans.copyWith(
                          color: AppColors.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Search title, quote, vocabulary...',
                          hintStyle: AppTypography.labelSmall.copyWith(
                            color: AppColors.onSurfaceVariant,
                          ),
                          prefixIcon: const Icon(
                            Icons.search,
                            color: AppColors.onSurfaceVariant,
                            size: 20,
                          ),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: AppColors.surfaceContainer,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: AppSpacing.borderRadiusLg,
                            borderSide:
                                const BorderSide(color: AppColors.cardBorder),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: AppSpacing.borderRadiusLg,
                            borderSide:
                                const BorderSide(color: AppColors.cardBorder),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: AppSpacing.borderRadiusLg,
                            borderSide:
                                const BorderSide(color: AppColors.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Category Filter Pills
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: ['All', 'Quotes', 'Vocabulary', 'Notes']
                              .map(
                                (category) => Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    label: Text(category),
                                    selected: _selectedCategory == category,
                                    onSelected: (selected) {
                                      if (selected) {
                                        setState(() {
                                          _selectedCategory = category;
                                        });
                                      }
                                    },
                                    selectedColor: AppColors.primaryContainer,
                                    backgroundColor: AppColors.surfaceContainer,
                                    labelStyle: AppTypography.labelSmall.copyWith(
                                      color: _selectedCategory == category
                                          ? AppColors.onPrimaryContainer
                                          : AppColors.onSurfaceVariant,
                                      fontWeight: _selectedCategory == category
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: AppSpacing.borderRadiusFull,
                                      side: BorderSide(
                                        color: _selectedCategory == category
                                            ? AppColors.primaryContainer
                                            : AppColors.cardBorder,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Divider(),
                    ],
                  ),
                ),
              ),

              // Saved Readings List
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 16, 120),
                sliver: filtered.isEmpty
                    ? SliverToBoxAdapter(
                        child: Container(
                          padding: const EdgeInsets.all(40),
                          alignment: Alignment.center,
                          child: Column(
                            children: [
                              Icon(
                                Icons.bookmark_outline,
                                size: 48,
                                color: AppColors.outlineVariant,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No entries found matching filters',
                                style: AppTypography.bodySans,
                              ),
                            ],
                          ),
                        ),
                      )
                    : SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final entry = filtered[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: InkWell(
                                onTap: () {
                                  widget.onEntryTapped(entry);
                                  ExplanationSheet.show(context, entry);
                                },
                                borderRadius: AppSpacing.borderRadiusLg,
                                child: _EntryCard(
                                  entry: entry,
                                  onBookmarkToggled: () =>
                                      widget.onBookmarkToggled(entry),
                                ),
                              ),
                            );
                          },
                          childCount: filtered.length,
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  final ReadingEntry entry;
  final VoidCallback onBookmarkToggled;

  const _EntryCard({
    required this.entry,
    required this.onBookmarkToggled,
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
                entry.date,
                style: AppTypography.labelCaps,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHighest,
                    borderRadius: AppSpacing.borderRadiusFull,
                  ),
                  child: Text(
                    entry.bookTitle,
                    style: AppTypography.headlineSmall.copyWith(
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                      color: AppColors.primary,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Content Rendering (Vocabulary vs Quote)
          if (entry.type == EntryType.vocabulary) ...[
            Text(
              entry.word ?? '',
              style: AppTypography.headlineSmall.copyWith(
                color: AppColors.primary,
                fontSize: 26,
              ),
            ),
            if (entry.phonetic != null) ...[
              const SizedBox(height: 2),
              Text(
                entry.phonetic!,
                style: AppTypography.labelMedium.copyWith(
                  fontStyle: FontStyle.italic,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ] else ...[
            Text(
              entry.content,
              style: AppTypography.excerptItalic.copyWith(
                color: AppColors.onSurface,
              ),
            ),
          ],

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
                  entry.type == EntryType.vocabulary
                      ? 'DEFINITION'
                      : 'ANALYSIS',
                  style: AppTypography.labelCaps.copyWith(
                    color: AppColors.primaryFixedDim,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.type == EntryType.vocabulary
                      ? entry.content
                      : entry.analysis,
                  style: AppTypography.bodySans,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: entry.tags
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
              ),
              IconButton(
                onPressed: onBookmarkToggled,
                icon: Icon(
                  entry.isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                  size: 20,
                  color: entry.isBookmarked
                      ? AppColors.primary
                      : AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
