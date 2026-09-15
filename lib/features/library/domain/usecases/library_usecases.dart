import '../../../../models/reading_entry.dart';
import '../repositories/library_repository.dart';

class FetchLibraryEntriesUseCase {
  const FetchLibraryEntriesUseCase(this._repository);

  final LibraryRepository _repository;

  Future<List<ReadingEntry>> call({
    int page = 0,
    int pageSize = 20,
    String? query,
  }) {
    return _repository.fetchEntries(
      page: page,
      pageSize: pageSize,
      query: query,
    );
  }
}

class ToggleLibraryBookmarkUseCase {
  const ToggleLibraryBookmarkUseCase(this._repository);

  final LibraryRepository _repository;

  Future<void> call(String entryId, {required bool value}) {
    return _repository.toggleBookmark(entryId, value: value);
  }
}
