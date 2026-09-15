import 'package:equatable/equatable.dart';
import '../../../../models/user_book.dart';

sealed class BookshelfState extends Equatable {
  const BookshelfState();

  @override
  List<Object?> get props => [];
}

final class BookshelfInitial extends BookshelfState {
  const BookshelfInitial();
}

final class BookshelfLoading extends BookshelfState {
  const BookshelfLoading();
}

final class BookshelfLoaded extends BookshelfState {
  const BookshelfLoaded(this.books);

  final List<UserBook> books;

  List<UserBook> get readingBooks =>
      books.where((b) => b.status == ReadingStatus.currentlyReading).toList();

  List<UserBook> get wantToReadBooks =>
      books.where((b) => b.status == ReadingStatus.wantToRead).toList();

  List<UserBook> get completedBooks =>
      books.where((b) => b.status == ReadingStatus.completed).toList();

  @override
  List<Object?> get props => [books];
}

final class BookshelfError extends BookshelfState {
  const BookshelfError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
