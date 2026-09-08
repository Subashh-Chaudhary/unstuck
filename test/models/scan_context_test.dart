import 'package:flutter_test/flutter_test.dart';
import 'package:unstuck/models/scan_context.dart';
import 'package:unstuck/models/user_book.dart';

void main() {
  group('ScanContext sealed class', () {
    String resolveTitle(ScanContext sc) => switch (sc) {
      BookScanContext(:final bookTitle) => bookTitle,
      QuickScanContext() => 'Quick Scan',
    };

    test('BookScanContext preserves book metadata and matches pattern', () {
      const bookCtx = BookScanContext(
        bookTitle: 'Atomic Habits',
        author: 'James Clear',
        bookId: 'book-123',
        userBookId: 'ub-456',
        chapter: 'Chapter 1',
      );

      expect(bookCtx.bookTitle, equals('Atomic Habits'));
      expect(bookCtx.author, equals('James Clear'));
      expect(bookCtx.bookId, equals('book-123'));
      expect(bookCtx.userBookId, equals('ub-456'));
      expect(bookCtx.chapter, equals('Chapter 1'));
      expect(resolveTitle(bookCtx), equals('Atomic Habits'));
    });

    test('QuickScanContext has fallback constants and matches pattern', () {
      const quickCtx = QuickScanContext();

      expect(QuickScanContext.fallbackTitle, equals('Quick Scan'));
      expect(QuickScanContext.fallbackAuthor, equals('Unknown'));
      expect(resolveTitle(quickCtx), equals('Quick Scan'));
    });
  });

  group('UserBook model', () {
    test('fromJson and toInsertJson work correctly', () {
      final json = {
        'id': 'ub-1',
        'user_id': 'u-1',
        'book_id': 'b-1',
        'status': 'currently_reading',
        'rating': 5,
        'books': {
          'title': 'Deep Work',
          'author': 'Cal Newport',
          'cover_url': 'https://example.com/cover.jpg',
          'isbn': '9781455586691',
        },
      };

      final book = UserBook.fromJson(json);
      expect(book.userBookId, equals('ub-1'));
      expect(book.bookId, equals('b-1'));
      expect(book.title, equals('Deep Work'));
      expect(book.author, equals('Cal Newport'));
      expect(book.status, equals(ReadingStatus.currentlyReading));
      expect(book.rating, equals(5.0));

      final insertJson = book.toInsertJson(userId: 'u-1');
      expect(insertJson['user_id'], equals('u-1'));
      expect(insertJson['book_id'], equals('b-1'));
      expect(insertJson['status'], equals('currently_reading'));
    });
  });
}
