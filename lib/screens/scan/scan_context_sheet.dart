import 'package:flutter/material.dart';
import '../../models/scan_context.dart';
import '../../models/user_book.dart';
import '../../services/bookshelf_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_typography.dart';

/// Bottom sheet that lets the user choose a scan context before the camera opens.
///
/// Returns a [ScanContext] via [Navigator.pop]:
/// - [BookScanContext] when the user picks a book or types title/author
/// - [QuickScanContext] when the user taps "Quick Scan"
///
/// Usage:
/// ```dart
/// final ctx = await ScanContextSheet.show(context);
/// if (ctx != null) { /* open camera */ }
/// ```
class ScanContextSheet extends StatefulWidget {
  const ScanContextSheet({super.key});

  /// Shows the sheet and returns the chosen [ScanContext], or null if dismissed.
  static Future<ScanContext?> show(BuildContext context) {
    return showModalBottomSheet<ScanContext>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ScanContextSheet(),
    );
  }

  @override
  State<ScanContextSheet> createState() => _ScanContextSheetState();
}

class _ScanContextSheetState extends State<ScanContextSheet> {
  final BookshelfService _bookshelfService = BookshelfService();
  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _authorCtrl = TextEditingController();
  final TextEditingController _chapterCtrl = TextEditingController();

  List<UserBook> _shelfBooks = [];
  bool _isLoading = true;
  bool _showManualEntry = false;
  bool _showChapterField = false;
  UserBook? _selectedBook;

  @override
  void initState() {
    super.initState();
    // Instant sync load from cache to prevent blank spinner lag
    final cached = _bookshelfService.cachedBooks;
    if (cached.isNotEmpty) {
      _shelfBooks = List.from(cached);
      _isLoading = false;
      _showManualEntry = false;
    }
    _loadShelf();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _chapterCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadShelf() async {
    final books = await _bookshelfService.fetchMyBooks();
    if (mounted) {
      setState(() {
        _shelfBooks = books;
        _isLoading = false;
        if (books.isEmpty) {
          _showManualEntry = true;
        }
      });
    }
  }

  void _selectBook(UserBook book) {
    setState(() {
      _selectedBook = _selectedBook?.bookId == book.bookId ? null : book;
      _showManualEntry = false;
    });
  }

  void _confirmBook() {
    if (_selectedBook != null) {
      Navigator.of(context).pop(
        BookScanContext(
          bookTitle: _selectedBook!.title,
          author: _selectedBook!.author,
          bookId: _selectedBook!.bookId,
          userBookId: _selectedBook!.userBookId,
          chapter: _chapterCtrl.text.trim().isEmpty ? null : _chapterCtrl.text.trim(),
        ),
      );
    } else if (_titleCtrl.text.trim().isNotEmpty) {
      Navigator.of(context).pop(
        BookScanContext(
          bookTitle: _titleCtrl.text.trim(),
          author: _authorCtrl.text.trim().isEmpty
              ? 'Unknown Author'
              : _authorCtrl.text.trim(),
          chapter: _chapterCtrl.text.trim().isEmpty ? null : _chapterCtrl.text.trim(),
        ),
      );
    }
  }

  void _quickScan() {
    Navigator.of(context).pop(const QuickScanContext());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomPad = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Title
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.accentGold.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.menu_book_rounded,
                    size: 17, color: AppColors.accentGold),
              ),
              const SizedBox(width: 10),
              Text(
                'Scanning from a book?',
                style: AppTypography.headlineSmall.copyWith(
                  color: colorScheme.primary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pick a book for context — or do a quick scan.',
            style: AppTypography.bodySans.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),

          // ── Bookshelf horizontal scroller ──────────────────────────
          if (_isLoading)
            const SizedBox(
              height: 80,
              child: Center(child: CircularProgressIndicator(color: AppColors.accentGold)),
            )
          else if (_shelfBooks.isNotEmpty) ...[
            Text(
              'MY BOOKSHELF',
              style: AppTypography.labelCaps.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontSize: 10,
                letterSpacing: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 86,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _shelfBooks.length + 1, // +1 for "Enter manually"
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (ctx, i) {
                  if (i == _shelfBooks.length) {
                    return _AddBookTile(
                      onTap: () => setState(() {
                        _selectedBook = null;
                        _showManualEntry = true;
                      }),
                    );
                  }
                  final book = _shelfBooks[i];
                  final isSelected = _selectedBook?.bookId == book.bookId;
                  return _BookTile(
                    book: book,
                    isSelected: isSelected,
                    onTap: () => _selectBook(book),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],

          // ── Manual book entry (when toggled or shelf empty) ────────
          if (_showManualEntry || _shelfBooks.isEmpty) ...[
            if (_shelfBooks.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'BOOK DETAILS',
                    style: AppTypography.labelCaps.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 10,
                      letterSpacing: 1.4,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() {
                      _showManualEntry = false;
                      _titleCtrl.clear();
                      _authorCtrl.clear();
                    }),
                    child: Text(
                      'Cancel',
                      style: AppTypography.bodySans.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            _SheetTextField(
              controller: _titleCtrl,
              hint: 'Book Title (e.g. Meditations)',
              icon: Icons.title_rounded,
            ),
            const SizedBox(height: 8),
            _SheetTextField(
              controller: _authorCtrl,
              hint: 'Author (e.g. Marcus Aurelius)',
              icon: Icons.person_outline_rounded,
            ),
            const SizedBox(height: 8),
          ],

          // ── Optional Chapter / Section field ───────────────────────
          if (_selectedBook != null && !_showChapterField)
            GestureDetector(
              onTap: () => setState(() => _showChapterField = true),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(Icons.add_rounded,
                        size: 14, color: colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Text(
                      'Add chapter or section (optional)',
                      style: AppTypography.bodySans.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          if (_showChapterField && _selectedBook != null) ...[
            _SheetTextField(
              controller: _chapterCtrl,
              hint: 'Chapter / Section (e.g. Chapter 4)',
              icon: Icons.bookmark_border_rounded,
            ),
            const SizedBox(height: 8),
          ],

          const SizedBox(height: 8),

          // ── Confirm / Scan with Book CTA ───────────────────────────
          if (_selectedBook != null || _showManualEntry) ...[
            ListenableBuilder(
              listenable: Listenable.merge([_titleCtrl, _authorCtrl]),
              builder: (ctx, _) {
                final canConfirm =
                    _selectedBook != null || _titleCtrl.text.trim().isNotEmpty;
                return SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: canConfirm ? _confirmBook : null,
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: Text(
                      _selectedBook != null
                          ? 'Scan "${_selectedBook!.title}"'
                          : 'Scan with this book',
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentGold,
                      foregroundColor: const Color(0xFF1A1200),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
          ],

          // ── Quick Scan CTA ─────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: _quickScan,
              icon: const Icon(Icons.bolt_rounded, size: 18),
              label: const Text('Quick Scan — no book needed'),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.onSurfaceVariant,
                side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Private sub-widgets ──────────────────────────────────────────────────────

class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.isSelected,
    required this.onTap,
  });

  final UserBook book;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 68,
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.accentGold.withValues(alpha: 0.14)
                : colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.accentGold : colorScheme.outlineVariant.withValues(alpha: 0.5),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isSelected)
                const Icon(Icons.check_circle_rounded,
                    size: 18, color: AppColors.accentGold)
              else
                Icon(
                  Icons.menu_book_rounded,
                  size: 22,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  book.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(
                    fontSize: 10,
                    color: isSelected ? AppColors.accentGold : colorScheme.onSurfaceVariant,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddBookTile extends StatelessWidget {
  const _AddBookTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 68,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              width: 1.0,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.add_rounded,
                size: 22,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 6),
              Text(
                'Enter manually',
                textAlign: TextAlign.center,
                style: AppTypography.labelSmall.copyWith(
                  fontSize: 10,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetTextField extends StatelessWidget {
  const _SheetTextField({
    required this.controller,
    required this.hint,
    required this.icon,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return TextField(
      controller: controller,
      style: AppTypography.bodySans.copyWith(
        color: colorScheme.onSurface,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTypography.labelSmall.copyWith(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
          fontSize: 13,
        ),
        prefixIcon: Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
        filled: true,
        fillColor: colorScheme.surfaceContainerHigh,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.accentGold, width: 1.5),
        ),
      ),
    );
  }
}
