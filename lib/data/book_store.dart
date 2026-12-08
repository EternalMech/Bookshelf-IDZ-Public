import '../models/book.dart';

abstract interface class BookStore {
  Future<List<Book>> load();
  Future<Book> add(String title, String author);
  Future<Book> changeStatus(String id, ReadingStatus status);
  Future<void> delete(String id);
}
