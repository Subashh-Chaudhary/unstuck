import '../../../../models/user_book.dart';

abstract class BookshelfRepository {
  Future<List<UserBook>> fetchMyBooks();
  Future<void> updateStatus(String userBookId, ReadingStatus status);
  Future<void> removeBook(String userBookId);
}
