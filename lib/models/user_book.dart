/// Represents a row in `public.user_books` joined with `public.books`.
///
/// Used in the Bookshelf tab and the pre-scan context sheet.
class UserBook {
  const UserBook({
    required this.userBookId,
    required this.bookId,
    required this.title,
    required this.author,
    required this.status,
    this.coverUrl,
    this.isbn,
    this.rating,
    this.startedAt,
    this.finishedAt,
  });

  /// `user_books.id`
  final String userBookId;

  /// `books.id`
  final String bookId;

  final String title;
  final String author;
  final ReadingStatus status;
  final String? coverUrl;
  final String? isbn;

  /// 0.0 – 5.0
  final double? rating;
  final DateTime? startedAt;
  final DateTime? finishedAt;

  factory UserBook.fromJson(Map<String, dynamic> json) {
    final bookJson = json['books'] as Map<String, dynamic>?;
    return UserBook(
      userBookId: json['id'] as String,
      bookId: (bookJson?['id'] ?? json['book_id']) as String,
      title: (bookJson?['title'] ?? 'Unknown Title') as String,
      author: (bookJson?['author'] ?? 'Unknown Author') as String,
      coverUrl: bookJson?['cover_url'] as String?,
      isbn: bookJson?['isbn'] as String?,
      status: ReadingStatus.fromValue(json['status'] as String?),
      rating: (json['rating'] as num?)?.toDouble(),
      startedAt: json['started_at'] != null
          ? DateTime.tryParse(json['started_at'] as String)
          : null,
      finishedAt: json['finished_at'] != null
          ? DateTime.tryParse(json['finished_at'] as String)
          : null,
    );
  }

  UserBook copyWith({
    String? userBookId,
    String? bookId,
    String? title,
    String? author,
    ReadingStatus? status,
    String? coverUrl,
    String? isbn,
    double? rating,
    DateTime? startedAt,
    DateTime? finishedAt,
  }) {
    return UserBook(
      userBookId: userBookId ?? this.userBookId,
      bookId: bookId ?? this.bookId,
      title: title ?? this.title,
      author: author ?? this.author,
      status: status ?? this.status,
      coverUrl: coverUrl ?? this.coverUrl,
      isbn: isbn ?? this.isbn,
      rating: rating ?? this.rating,
      startedAt: startedAt ?? this.startedAt,
      finishedAt: finishedAt ?? this.finishedAt,
    );
  }

  Map<String, dynamic> toInsertJson({required String userId}) {
    return {
      'user_id': userId,
      'book_id': bookId,
      'status': status.value,
    };
  }
}

enum ReadingStatus {
  wantToRead('want_to_read', 'Want to Read'),
  currentlyReading('currently_reading', 'Currently Reading'),
  completed('completed', 'Completed'),
  dnf('dnf', 'Did Not Finish');

  const ReadingStatus(this.value, this.label);
  final String value;
  final String label;

  static ReadingStatus fromValue(String? value) {
    return ReadingStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ReadingStatus.currentlyReading,
    );
  }
}
