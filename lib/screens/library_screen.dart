import 'dart:async';
import 'package:flutter/material.dart';
import '../models/reading_entry.dart';
import '../services/reading_entries_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';
import '../widgets/auth_profile_button.dart';
import 'explanation_sheet.dart';
import 'offline_screen.dart';

/// The user's personal reading log — all saved AI explanations, quotes,
/// and vocabulary entries, fetched live from Supabase.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final ReadingEntriesService _service = ReadingEntriesService();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  List<ReadingEntry> _entries = [];
  bool _isLoading = true;
  bool _hasError = false;
  double _scrollProgress = 0.0;
  String _selectedCategory = 'All';
  String _searchQuery = '';
  int _page = 0;
  bool _hasMore = true;

  static const int _pageSize = 20;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadEntries();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    final cur = _scrollController.position.pixels;
    if (max > 0) {
      setState(() {
        _scrollProgress = (cur / max).clamp(0.0, 1.0);
      });
    }
    // Pagination trigger
    if (cur >= max - 200 && _hasMore && !_isLoading) {
      _loadMore();
    }
  }

  Future<void> _loadEntries({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _page = 0;
        _entries = [];
        _hasMore = true;
        _isLoading = true;
        _hasError = false;
      });
    } else {
      setState(() => _isLoading = true);
    }

    try {
      final fresh = await _service.fetchMyEntries(
        page: _page,
        pageSize: _pageSize,
        query: _searchQuery.isEmpty ? null : _searchQuery,
      );
      if (!mounted) return;
      setState(() {
        _entries = refresh ? fresh : [..._entries, ...fresh];
        _hasMore = fresh.length == _pageSize;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() { _isLoading = false; _hasError = true; });
    }
  }

  Future<void> _loadMore() async {
    _page++;
    await _loadEntries();
  }

  List<ReadingEntry> get _filtered {
    return _entries.where((e) {
      if (_selectedCategory == 'Quotes' && e.type != EntryType.quote) return false;
      if (_selectedCategory == 'Vocabulary' && e.type != EntryType.vocabulary) return false;
      if (_selectedCategory == 'Notes' && e.type != EntryType.note) return false;
      return true;
    }).toList();
  }

  int _countFor(String cat) {
    if (cat == 'All') return _entries.length;
    if (cat == 'Quotes') return _entries.where((e) => e.type == EntryType.quote).length;
    if (cat == 'Vocabulary') return _entries.where((e) => e.type == EntryType.vocabulary).length;
    if (cat == 'Notes') return _entries.where((e) => e.type == EntryType.note).length;
    return 0;
  }

  void _onSearchChanged(String val) {
    setState(() => _searchQuery = val);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) {
        _loadEntries(refresh: true);
      }
    });
  }

  void _toggleBookmark(ReadingEntry entry) {
    setState(() => entry.isBookmarked = !entry.isBookmarked);
    _service.toggleBookmark(entry.id, value: entry.isBookmarked);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Scroll progress line
          Positioned(
            left: 10, top: 0, bottom: 0,
            child: SizedBox(
              width: 2,
              child: Stack(
                children: [
                  Container(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                  FractionallySizedBox(
                    heightFactor: _scrollProgress,
                    child: Container(color: colorScheme.primary),
                  ),
                ],
              ),
            ),
          ),

          CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 56, 16, 16),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: FittedBox(
                              alignment: Alignment.centerLeft,
                              fit: BoxFit.scaleDown,
                              child: Text(
                                'Library',
                                style: AppTypography.displayLarge.copyWith(
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          IconButton(
                            icon: const Icon(Icons.refresh_rounded, size: 20),
                            color: colorScheme.onSurfaceVariant,
                            onPressed: () => _loadEntries(refresh: true),
                          ),
                          const AuthProfileButton(),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your saved scans & reading insights',
                        style: AppTypography.bodySans.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Search bar
                      TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        style: AppTypography.bodySans.copyWith(color: colorScheme.onSurface),
                        decoration: InputDecoration(
                          hintText: 'Search title, quote, vocabulary...',
                          hintStyle: AppTypography.labelSmall.copyWith(color: colorScheme.onSurfaceVariant),
                          prefixIcon: Icon(Icons.search, color: colorScheme.onSurfaceVariant, size: 20),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    _onSearchChanged('');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: colorScheme.surfaceContainer,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(borderRadius: AppSpacing.borderRadiusLg, borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5))),
                          enabledBorder: OutlineInputBorder(borderRadius: AppSpacing.borderRadiusLg, borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5))),
                          focusedBorder: OutlineInputBorder(borderRadius: AppSpacing.borderRadiusLg, borderSide: BorderSide(color: colorScheme.primary)),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Segmented Boutique Category Filter Bar
                      _CategoryFilterBar(
                        selectedCategory: _selectedCategory,
                        onSelected: (cat) => setState(() => _selectedCategory = cat),
                        countFor: _countFor,
                      ),
                      const SizedBox(height: 18),
                      Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                    ],
                  ),
                ),
              ),

              // State: loading first page
              if (_isLoading && _entries.isEmpty)
                SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: colorScheme.primary)),
                )

              // State: error
              else if (_hasError)
                SliverFillRemaining(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.wifi_off_rounded, size: 44, color: colorScheme.outlineVariant),
                          const SizedBox(height: 14),
                          Text(
                            'Could not load entries',
                            style: AppTypography.headlineSmall.copyWith(
                              color: colorScheme.onSurface,
                              fontSize: 18,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Check your network connection to sync your library.',
                            style: AppTypography.bodySans.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton(
                                onPressed: () => _loadEntries(refresh: true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.accentGold,
                                  foregroundColor: const Color(0xFF131315),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                ),
                                child: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w600)),
                              ),
                              const SizedBox(width: 12),
                              OutlinedButton(
                                onPressed: () {
                                  OfflineScreen.push(
                                    context,
                                    onReconnected: () => _loadEntries(refresh: true),
                                  );
                                },
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(color: colorScheme.outlineVariant),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                ),
                                child: Text(
                                  'Troubleshoot',
                                  style: TextStyle(color: colorScheme.onSurface),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                )

              // State: empty
              else if (filtered.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.bookmark_border_rounded, size: 48, color: colorScheme.outlineVariant),
                        const SizedBox(height: 16),
                        Text(
                          _searchQuery.isNotEmpty ? 'No results found' : 'No entries yet',
                          style: AppTypography.headlineSmall.copyWith(color: colorScheme.onSurface),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _searchQuery.isNotEmpty ? 'Try a different search term' : 'Scan a passage to get started',
                          style: AppTypography.bodySans.copyWith(color: colorScheme.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )

              // State: list
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 16, 120),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        if (i == filtered.length) {
                          return _isLoading
                              ? Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Center(child: CircularProgressIndicator(color: colorScheme.primary)),
                                )
                              : const SizedBox(height: 24);
                        }
                        final entry = filtered[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: InkWell(
                            onTap: () => ExplanationSheet.show(context, entry),
                            borderRadius: AppSpacing.borderRadiusLg,
                            child: _LibraryEntryCard(
                              entry: entry,
                              onBookmarkToggled: () => _toggleBookmark(entry),
                            ),
                          ),
                        );
                      },
                      childCount: filtered.length + 1, // +1 for load-more indicator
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

// ─── Entry Card ───────────────────────────────────────────────────────────────

class _LibraryEntryCard extends StatelessWidget {
  const _LibraryEntryCard({required this.entry, required this.onBookmarkToggled});
  final ReadingEntry entry;
  final VoidCallback onBookmarkToggled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isQuickScan = entry.bookTitle == 'Quick Scan';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: AppSpacing.borderRadiusLg,
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                entry.date,
                style: AppTypography.labelCaps.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isQuickScan
                        ? colorScheme.surfaceContainerHighest
                        : colorScheme.primaryContainer.withValues(alpha: 0.5),
                    borderRadius: AppSpacing.borderRadiusFull,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isQuickScan ? Icons.bolt_rounded : Icons.menu_book_rounded,
                        size: 11,
                        color: isQuickScan ? colorScheme.onSurfaceVariant : colorScheme.primary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          entry.bookTitle,
                          style: AppTypography.headlineSmall.copyWith(
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                            color: isQuickScan ? colorScheme.onSurfaceVariant : colorScheme.primary,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (entry.type == EntryType.vocabulary) ...[
            Text(
              entry.word ?? '',
              style: AppTypography.headlineSmall.copyWith(color: colorScheme.primary, fontSize: 24),
            ),
            if (entry.phonetic != null)
              Text(
                entry.phonetic!,
                style: AppTypography.labelMedium.copyWith(fontStyle: FontStyle.italic, color: colorScheme.onSurfaceVariant),
              ),
          ] else
            Text(
              entry.content,
              style: AppTypography.excerptItalic.copyWith(color: colorScheme.onSurface),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.only(left: 12),
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: colorScheme.primaryContainer, width: 2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.type == EntryType.vocabulary ? 'DEFINITION' : 'ANALYSIS',
                  style: AppTypography.labelCaps.copyWith(color: colorScheme.primary, letterSpacing: 1.5),
                ),
                const SizedBox(height: 4),
                Text(
                  entry.type == EntryType.vocabulary ? entry.content : entry.analysis,
                  style: AppTypography.bodySans.copyWith(color: colorScheme.onSurface),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6, runSpacing: 4,
                  children: entry.tags.take(3).map((tag) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHigh,
                      borderRadius: AppSpacing.borderRadiusSm,
                    ),
                    child: Text(
                      tag.toUpperCase(),
                      style: AppTypography.labelCaps.copyWith(fontSize: 10, color: colorScheme.onSurfaceVariant),
                    ),
                  )).toList(),
                ),
              ),
              IconButton(
                onPressed: onBookmarkToggled,
                icon: Icon(
                  entry.isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_border,
                  size: 20,
                  color: entry.isBookmarked ? AppColors.accentGold : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Boutique Segmented Category Filter Bar ─────────────────────────────────

class _CategoryFilterBar extends StatelessWidget {
  final String selectedCategory;
  final ValueChanged<String> onSelected;
  final int Function(String) countFor;

  const _CategoryFilterBar({
    required this.selectedCategory,
    required this.onSelected,
    required this.countFor,
  });

  static const List<({String label, IconData icon})> _categories = [
    (label: 'All', icon: Icons.grid_view_rounded),
    (label: 'Quotes', icon: Icons.format_quote_rounded),
    (label: 'Vocabulary', icon: Icons.translate_rounded),
    (label: 'Notes', icon: Icons.sticky_note_2_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Container(
        height: 42,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(21),
          border: Border.all(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: _categories.map((cat) {
            final isSelected = selectedCategory == cat.label;
            final count = countFor(cat.label);

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: GestureDetector(
                onTap: () => onSelected(cat.label),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colorScheme.primaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        cat.icon,
                        size: 14,
                        color: isSelected
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        cat.label,
                        style: AppTypography.labelSmall.copyWith(
                          fontSize: 12.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? colorScheme.onPrimaryContainer.withValues(alpha: 0.15)
                                : colorScheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: isSelected
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

