import '../../../../models/user_book.dart';
import '../repositories/bookshelf_repository.dart';

class FetchMyBooksUseCase {
  const FetchMyBooksUseCase(this._repository);

  final BookshelfRepository _repository;

  Future<List<UserBook>> call() => _repository.fetchMyBooks();
}

class UpdateBookStatusUseCase {
  const UpdateBookStatusUseCase(this._repository);

  final BookshelfRepository _repository;

  Future<void> call(String userBookId, ReadingStatus status) {
    return _repository.updateStatus(userBookId, status);
  }
}

class RemoveBookUseCase {
  const RemoveBookUseCase(this._repository);

  final BookshelfRepository _repository;

  Future<void> call(String userBookId) => _repository.removeBook(userBookId);
}
