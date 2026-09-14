import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_book.dart';

/// Service for bookshelf (user_books + books) operations against Supabase.
class BookshelfService {
  static final BookshelfService _instance = BookshelfService._internal();
  factory BookshelfService() => _instance;
  BookshelfService._internal();

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get _userId => _client?.auth.currentUser?.id;

  List<UserBook>? _cachedBooks;
  List<UserBook> get cachedBooks => _cachedBooks ?? const [];

  // ─────────────────────────────────────────────────────────────
  // Fetch
  // ─────────────────────────────────────────────────────────────

  /// Fetches all books on the current user's shelf, joined with book metadata.
  Future<List<UserBook>> fetchMyBooks({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedBooks != null) {
      return _cachedBooks!;
    }

    final client = _client;
    final userId = _userId;
    if (client == null || userId == null) return _cachedBooks ?? [];

    try {
      final rows = await client
          .from('user_books')
          .select('*, books(id, title, author, cover_url, isbn)')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final books = (rows as List)
          .map((row) => UserBook.fromJson(row as Map<String, dynamic>))
          .toList();
      _cachedBooks = books;
      return books;
    } catch (e) {
      debugPrint('BookshelfService.fetchMyBooks error: $e');
      return _cachedBooks ?? [];
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Upsert (used by scan flow to auto-add books)
  // ─────────────────────────────────────────────────────────────

  /// Finds or creates a `books` entry for [title] + [author], then upserts
  /// a `user_books` row for the current user.
  ///
  /// Returns the resulting [UserBook], or `null` on error.
  /// Called automatically when a book-context scan is saved.
  Future<UserBook?> upsertBook({
    required String title,
    required String author,
    String? existingBookId,
  }) async {
    final client = _client;
    final userId = _userId;
    if (client == null || userId == null) return null;

    try {
      String bookId;

      if (existingBookId != null) {
        bookId = existingBookId;
      } else {
        // Find or create the book record
        final existing = await client
            .from('books')
            .select('id')
            .ilike('title', title.trim())
            .ilike('author', author.trim())
            .maybeSingle();

        if (existing != null) {
          bookId = existing['id'] as String;
        } else {
          final inserted = await client
              .from('books')
              .insert({
                'title': title.trim(),
                'author': author.trim(),
                'created_by': userId,
                'is_verified': false,
              })
              .select('id')
              .single();
          bookId = inserted['id'] as String;
        }
      }

      // Upsert user_books row
      final userBookRow = await client
          .from('user_books')
          .upsert(
            {
              'user_id': userId,
              'book_id': bookId,
              'status': ReadingStatus.currentlyReading.value,
            },
            onConflict: 'user_id,book_id',
          )
          .select('*, books(id, title, author, cover_url, isbn)')
          .single();

      final newBook = UserBook.fromJson(userBookRow);
      if (_cachedBooks != null) {
        final existingIdx = _cachedBooks!.indexWhere((b) => b.userBookId == newBook.userBookId);
        if (existingIdx >= 0) {
          _cachedBooks![existingIdx] = newBook;
        } else {
          _cachedBooks!.insert(0, newBook);
        }
      }
      return newBook;
    } catch (e) {
      debugPrint('BookshelfService.upsertBook error: $e');
      return null;
    }
  }

  /// Updates the reading status of a shelf entry.
  Future<void> updateStatus(String userBookId, ReadingStatus status) async {
    final client = _client;
    if (client == null) return;
    try {
      await client
          .from('user_books')
          .update({'status': status.value})
          .eq('id', userBookId);
      if (_cachedBooks != null) {
        final idx = _cachedBooks!.indexWhere((b) => b.userBookId == userBookId);
        if (idx >= 0) {
          _cachedBooks![idx] = _cachedBooks![idx].copyWith(status: status);
        }
      }
    } catch (e) {
      debugPrint('BookshelfService.updateStatus error: $e');
    }
  }

  /// Removes a book from the user's shelf.
  Future<void> removeBook(String userBookId) async {
    final client = _client;
    if (client == null) return;
    try {
      await client.from('user_books').delete().eq('id', userBookId);
      _cachedBooks?.removeWhere((b) => b.userBookId == userBookId);
    } catch (e) {
      debugPrint('BookshelfService.removeBook error: $e');
    }
  }
}
