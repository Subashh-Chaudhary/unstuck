import '../../../../models/reading_entry.dart';

abstract class LibraryRepository {
  Future<List<ReadingEntry>> fetchEntries({
    int page = 0,
    int pageSize = 20,
    String? query,
  });

  Future<void> toggleBookmark(String entryId, {required bool value});
}
