import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/reading_entry.dart';
import '../models/scan_context.dart';

/// Service for reading_entries CRUD operations against Supabase.
class ReadingEntriesService {
  static final ReadingEntriesService _instance = ReadingEntriesService._internal();
  factory ReadingEntriesService() => _instance;
  ReadingEntriesService._internal();

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  String? get _userId => _client?.auth.currentUser?.id;

  // ─────────────────────────────────────────────────────────────
  // Fetch
  // ─────────────────────────────────────────────────────────────

  /// Fetches the current user's reading entries, newest first.
  ///
  /// Optional [query] performs a full-text search on target_content + analysis.
  /// Paginates with [page] × [pageSize].
  Future<List<ReadingEntry>> fetchMyEntries({
    int page = 0,
    int pageSize = 20,
    String? query,
  }) async {
    final client = _client;
    final userId = _userId;
    if (client == null || userId == null) return [];

    try {
      var request = client
          .from('reading_entries')
          .select('*, reading_entry_tags(tag_id, tags(name))')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .range(page * pageSize, (page + 1) * pageSize - 1);

      if (query != null && query.trim().isNotEmpty) {
        // Uses pg_trgm similarity search via PostgREST full-text
        request = client
            .from('reading_entries')
            .select('*, reading_entry_tags(tag_id, tags(name))')
            .eq('user_id', userId)
            .or('target_content.ilike.%$query%,analysis.ilike.%$query%,book_title.ilike.%$query%')
            .order('created_at', ascending: false)
            .range(page * pageSize, (page + 1) * pageSize - 1);
      }

      final rows = await request;
      return (rows as List).map((row) {
        final tagNames = _extractTagNames(row);
        return ReadingEntry.fromJson(row as Map<String, dynamic>, tags: tagNames);
      }).toList();
    } catch (e) {
      debugPrint('ReadingEntriesService.fetchMyEntries error: $e');
      return [];
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Save
  // ─────────────────────────────────────────────────────────────

  /// Inserts a new [ReadingEntry] to Supabase, linking scan context metadata.
  ///
  /// [scanContext] determines whether the entry is linked to a book or is a
  /// quick scan (book_id = null).
  Future<ReadingEntry?> saveEntry(
    ReadingEntry entry, {
    ScanContext? scanContext,
  }) async {
    final client = _client;
    final userId = _userId;
    if (client == null || userId == null) return null;

    String? bookId;
    String? userBookId;

    if (scanContext is BookScanContext) {
      bookId = scanContext.bookId;
      userBookId = scanContext.userBookId;
    }

    try {
      final json = entry.toJson(
        userId: userId,
        bookId: bookId,
        userBookId: userBookId,
      )..remove('id'); // Let Supabase generate the UUID

      final inserted = await client
          .from('reading_entries')
          .insert(json)
          .select()
          .single();

      return ReadingEntry.fromJson(inserted, tags: entry.tags);
    } catch (e) {
      debugPrint('ReadingEntriesService.saveEntry error: $e');
      return null;
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Update
  // ─────────────────────────────────────────────────────────────

  /// Toggles the bookmark flag for an entry.
  Future<void> toggleBookmark(String entryId, {required bool value}) async {
    final client = _client;
    if (client == null) return;
    try {
      await client
          .from('reading_entries')
          .update({'is_bookmarked': value})
          .eq('id', entryId);
    } catch (e) {
      debugPrint('ReadingEntriesService.toggleBookmark error: $e');
    }
  }

  /// Deletes an entry by ID.
  Future<void> deleteEntry(String entryId) async {
    final client = _client;
    if (client == null) return;
    try {
      await client.from('reading_entries').delete().eq('id', entryId);
    } catch (e) {
      debugPrint('ReadingEntriesService.deleteEntry error: $e');
    }
  }

  // ─────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────

  List<String> _extractTagNames(dynamic row) {
    try {
      final tagRows = row['reading_entry_tags'] as List?;
      if (tagRows == null) return [];
      return tagRows
          .map((t) => (t['tags']?['name'] as String?) ?? '')
          .where((name) => name.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
