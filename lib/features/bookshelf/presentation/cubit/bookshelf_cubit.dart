import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../models/user_book.dart';
import '../../domain/repositories/bookshelf_repository.dart';
import '../../domain/usecases/bookshelf_usecases.dart';
import 'bookshelf_state.dart';

class BookshelfCubit extends Cubit<BookshelfState> {
  BookshelfCubit({
    required BookshelfRepository bookshelfRepository,
    FetchMyBooksUseCase? fetchMyBooks,
    UpdateBookStatusUseCase? updateBookStatus,
    RemoveBookUseCase? removeBook,
  })  : _fetchMyBooks = fetchMyBooks ?? FetchMyBooksUseCase(bookshelfRepository),
        _updateBookStatus = updateBookStatus ?? UpdateBookStatusUseCase(bookshelfRepository),
        _removeBook = removeBook ?? RemoveBookUseCase(bookshelfRepository),
        super(const BookshelfInitial());

  final FetchMyBooksUseCase _fetchMyBooks;
  final UpdateBookStatusUseCase _updateBookStatus;
  final RemoveBookUseCase _removeBook;

  Future<void> loadBooks({bool refresh = false}) async {
    if (!refresh && state is BookshelfLoading) return;

    if (refresh || state is! BookshelfLoaded) {
      emit(const BookshelfLoading());
    }

    try {
      final books = await _fetchMyBooks();
      emit(BookshelfLoaded(books));
    } catch (e) {
      emit(BookshelfError(e.toString()));
    }
  }

  Future<void> updateStatus(String userBookId, ReadingStatus status) async {
    final currentState = state;
    if (currentState is! BookshelfLoaded) return;

    final updated = currentState.books.map((b) {
      if (b.userBookId == userBookId) {
        return b.copyWith(status: status);
      }
      return b;
    }).toList();

    emit(BookshelfLoaded(updated));

    try {
      await _updateBookStatus(userBookId, status);
    } catch (_) {
      // Revert if API failed
      emit(currentState);
    }
  }

  Future<void> removeBook(String userBookId) async {
    final currentState = state;
    if (currentState is! BookshelfLoaded) return;

    final updated = currentState.books.where((b) => b.userBookId != userBookId).toList();
    emit(BookshelfLoaded(updated));

    try {
      await _removeBook(userBookId);
    } catch (_) {
      // Revert if API failed
      emit(currentState);
    }
  }
}
