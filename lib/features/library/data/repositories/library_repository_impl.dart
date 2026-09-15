import '../../../../models/reading_entry.dart';
import '../../../../services/reading_entries_service.dart';
import '../../domain/repositories/library_repository.dart';

class LibraryRepositoryImpl implements LibraryRepository {
  const LibraryRepositoryImpl(this._service);

  final ReadingEntriesService _service;

  @override
  Future<List<ReadingEntry>> fetchEntries({
    int page = 0,
    int pageSize = 20,
    String? query,
  }) {
    return _service.fetchMyEntries(
      page: page,
      pageSize: pageSize,
      query: query,
    );
  }

  @override
  Future<void> toggleBookmark(String entryId, {required bool value}) {
    return _service.toggleBookmark(entryId, value: value);
  }
}
