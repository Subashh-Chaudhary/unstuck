/// Represents the scanning context chosen by the user
/// before the camera scanner opens.
///
/// - [BookScanContext]: User picked a specific book from their Bookshelf
///   or typed a title/author. Gemini gets full book metadata.
/// - [QuickScanContext]: User wants zero-friction scanning with no book.
///   The entry is saved with `book_title = 'Quick Scan'`.
sealed class ScanContext {
  const ScanContext();
}

/// The user is scanning a passage from a known book.
class BookScanContext extends ScanContext {
  const BookScanContext({
    required this.bookTitle,
    required this.author,
    this.bookId,
    this.userBookId,
    this.chapter,
  });

  /// Display title of the book.
  final String bookTitle;

  /// Author name.
  final String author;

  /// Supabase `books.id` — non-null when chosen from Bookshelf.
  final String? bookId;

  /// Supabase `user_books.id` — non-null when chosen from Bookshelf.
  final String? userBookId;

  /// Optional chapter or section label (e.g. "Chapter 3", "Part II").
  final String? chapter;

  BookScanContext copyWith({
    String? bookTitle,
    String? author,
    String? bookId,
    String? userBookId,
    String? chapter,
  }) {
    return BookScanContext(
      bookTitle: bookTitle ?? this.bookTitle,
      author: author ?? this.author,
      bookId: bookId ?? this.bookId,
      userBookId: userBookId ?? this.userBookId,
      chapter: chapter ?? this.chapter,
    );
  }

  @override
  String toString() => 'BookScanContext(bookTitle: $bookTitle, author: $author)';
}

/// The user wants a quick, book-agnostic scan.
class QuickScanContext extends ScanContext {
  const QuickScanContext();

  /// Fallback book title used when saving to Supabase.
  static const String fallbackTitle = 'Quick Scan';

  /// Fallback author used when saving to Supabase.
  static const String fallbackAuthor = 'Unknown';

  @override
  String toString() => 'QuickScanContext()';
}
