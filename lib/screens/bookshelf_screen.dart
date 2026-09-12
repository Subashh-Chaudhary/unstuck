import 'package:flutter/material.dart';
import '../models/user_book.dart';
import '../services/bookshelf_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../theme/app_spacing.dart';

/// Bookshelf screen showing the user's books in three reading-status shelves.
class BookshelfScreen extends StatefulWidget {
  const BookshelfScreen({super.key});

  @override
  State<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends State<BookshelfScreen>
    with SingleTickerProviderStateMixin {
  final BookshelfService _service = BookshelfService();
  List<UserBook> _books = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  Future<void> _loadBooks() async {
    final books = await _service.fetchMyBooks();
    if (mounted) {
      setState(() {
        _books = books;
        _isLoading = false;
      });
    }
  }

  List<UserBook> _booksFor(ReadingStatus status) =>
      _books.where((b) => b.status == status).toList();

  Future<void> _updateStatus(UserBook book, ReadingStatus status) async {
    setState(() => book = UserBook(
          userBookId: book.userBookId,
          bookId: book.bookId,
          title: book.title,
          author: book.author,
          status: status,
          coverUrl: book.coverUrl,
        ));
    await _service.updateStatus(book.userBookId, status);
    await _loadBooks();
  }

  Future<void> _removeBook(UserBook book) async {
    await _service.removeBook(book.userBookId);
    await _loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: AppColors.accentGold,
        backgroundColor: colorScheme.surfaceContainer,
        onRefresh: _loadBooks,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bookshelf',
                      style: AppTypography.displayLarge.copyWith(color: colorScheme.primary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Books from your scans & reading journey',
                      style: AppTypography.bodySans.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            if (_isLoading)
              SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: colorScheme.primary)),
              )
            else if (_books.isEmpty)
              SliverFillRemaining(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.auto_stories_outlined, size: 52, color: colorScheme.outlineVariant),
                      const SizedBox(height: 18),
                      Text(
                        'Your bookshelf is empty',
                        style: AppTypography.headlineSmall.copyWith(color: colorScheme.onSurface),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Books appear here automatically when you do a book-context scan. You can also enter a book title in the Scan sheet.',
                        style: AppTypography.bodySans.copyWith(color: colorScheme.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              )
            else ...[
              _ShelfSection(
                title: '📖  Currently Reading',
                books: _booksFor(ReadingStatus.currentlyReading),
                onStatusChanged: _updateStatus,
                onRemove: _removeBook,
              ),
              _ShelfSection(
                title: '📚  Want to Read',
                books: _booksFor(ReadingStatus.wantToRead),
                onStatusChanged: _updateStatus,
                onRemove: _removeBook,
              ),
              _ShelfSection(
                title: '✅  Completed',
                books: _booksFor(ReadingStatus.completed),
                onStatusChanged: _updateStatus,
                onRemove: _removeBook,
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Shelf Section ────────────────────────────────────────────────────────────

class _ShelfSection extends StatelessWidget {
  const _ShelfSection({
    required this.title,
    required this.books,
    required this.onStatusChanged,
    required this.onRemove,
  });
  final String title;
  final List<UserBook> books;
  final Future<void> Function(UserBook, ReadingStatus) onStatusChanged;
  final Future<void> Function(UserBook) onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (books.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Text(
              title,
              style: AppTypography.labelCaps.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 11,
                letterSpacing: 1.4,
              ),
            ),
          ),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
              itemCount: books.length,
              separatorBuilder: (context, index) => const SizedBox(width: 12),
              itemBuilder: (context, i) => _BookCard(
                book: books[i],
                onStatusChanged: onStatusChanged,
                onRemove: onRemove,
              ),
            ),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}

// ─── Book Card ────────────────────────────────────────────────────────────────

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.onStatusChanged,
    required this.onRemove,
  });
  final UserBook book;
  final Future<void> Function(UserBook, ReadingStatus) onStatusChanged;
  final Future<void> Function(UserBook) onRemove;

  void _showOptions(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              book.title,
              style: AppTypography.headlineSmall.copyWith(color: colorScheme.primary),
            ),
            Text(book.author, style: AppTypography.bodySans.copyWith(color: colorScheme.onSurfaceVariant)),
            const SizedBox(height: 20),
            ...ReadingStatus.values.where((s) => s != book.status).map((s) =>
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_statusIcon(s), color: colorScheme.onSurfaceVariant, size: 20),
                title: Text('Move to ${s.label}', style: AppTypography.bodySans.copyWith(color: colorScheme.onSurface)),
                onTap: () {
                  Navigator.pop(context);
                  onStatusChanged(book, s);
                },
              ),
            ),
            Divider(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
              title: Text('Remove from shelf', style: AppTypography.bodySans.copyWith(color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(context);
                onRemove(book);
              },
            ),
          ],
        ),
      ),
    );
  }

  IconData _statusIcon(ReadingStatus s) {
    return switch (s) {
      ReadingStatus.currentlyReading => Icons.auto_stories_outlined,
      ReadingStatus.wantToRead => Icons.bookmark_add_outlined,
      ReadingStatus.completed => Icons.check_circle_outline,
      ReadingStatus.dnf => Icons.close_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GestureDetector(
      onTap: () => _showOptions(context),
      child: Container(
        width: 115,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: AppSpacing.borderRadiusLg,
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover / Placeholder
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHigh,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                  image: book.coverUrl != null
                      ? DecorationImage(
                          image: NetworkImage(book.coverUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: book.coverUrl == null
                    ? Center(
                        child: Icon(
                          Icons.menu_book_rounded,
                          size: 32,
                          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                        ),
                      )
                    : null,
              ),
            ),
            // Metadata
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurface,
                      fontSize: 11,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    book.author,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelSmall.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
