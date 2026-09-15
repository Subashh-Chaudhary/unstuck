import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/library_repository.dart';
import '../../domain/usecases/library_usecases.dart';
import 'library_state.dart';

class LibraryCubit extends Cubit<LibraryState> {
  LibraryCubit({
    required LibraryRepository libraryRepository,
    FetchLibraryEntriesUseCase? fetchEntries,
    ToggleLibraryBookmarkUseCase? toggleBookmark,
  })  : _fetchEntries = fetchEntries ?? FetchLibraryEntriesUseCase(libraryRepository),
        _toggleBookmark = toggleBookmark ?? ToggleLibraryBookmarkUseCase(libraryRepository),
        super(const LibraryInitial());

  final FetchLibraryEntriesUseCase _fetchEntries;
  final ToggleLibraryBookmarkUseCase _toggleBookmark;

  static const int _pageSize = 20;

  Future<void> loadEntries({String? query, bool refresh = false}) async {
    if (!refresh && state is LibraryLoading) return;

    if (refresh || state is! LibraryLoaded) {
      emit(const LibraryLoading());
    }

    try {
      final entries = await _fetchEntries(
        page: 0,
        pageSize: _pageSize,
        query: query,
      );

      emit(LibraryLoaded(
        entries: entries,
        hasMore: entries.length >= _pageSize,
        page: 0,
        query: query,
      ));
    } catch (e) {
      emit(LibraryError(e.toString()));
    }
  }

  Future<void> loadMore() async {
    final currentState = state;
    if (currentState is! LibraryLoaded || !currentState.hasMore) return;

    final nextPage = currentState.page + 1;

    try {
      final moreEntries = await _fetchEntries(
        page: nextPage,
        pageSize: _pageSize,
        query: currentState.query,
      );

      emit(currentState.copyWith(
        entries: [...currentState.entries, ...moreEntries],
        hasMore: moreEntries.length >= _pageSize,
        page: nextPage,
      ));
    } catch (e) {
      // Keep existing list on pagination failure
    }
  }

  Future<void> toggleBookmark(String entryId, {required bool isCurrentlyBookmarked}) async {
    final currentState = state;
    if (currentState is! LibraryLoaded) return;

    final updated = currentState.entries.map((e) {
      if (e.id == entryId) {
        return e.copyWith(isBookmarked: !isCurrentlyBookmarked);
      }
      return e;
    }).toList();

    emit(currentState.copyWith(entries: updated));

    try {
      await _toggleBookmark(entryId, value: !isCurrentlyBookmarked);
    } catch (_) {
      // Revert if API failed
      emit(currentState);
    }
  }
}
