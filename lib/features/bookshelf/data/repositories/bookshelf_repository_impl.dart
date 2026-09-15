import '../../../../models/user_book.dart';
import '../../../../services/bookshelf_service.dart';
import '../../domain/repositories/bookshelf_repository.dart';

class BookshelfRepositoryImpl implements BookshelfRepository {
  const BookshelfRepositoryImpl(this._service);

  final BookshelfService _service;

  @override
  Future<List<UserBook>> fetchMyBooks() => _service.fetchMyBooks();

  @override
  Future<void> updateStatus(String userBookId, ReadingStatus status) {
    return _service.updateStatus(userBookId, status);
  }

  @override
  Future<void> removeBook(String userBookId) => _service.removeBook(userBookId);
}
