import 'package:bookshelf_idz/data/auth_store.dart';
import 'package:bookshelf_idz/data/book_store.dart';
import 'package:bookshelf_idz/models/book.dart';

class MemoryBookStore implements BookStore {
  MemoryBookStore([List<Book>? value]) : value = List.of(value ?? []);
  final List<Book> value;
  bool failSave = false;
  bool failLoad = false;
  int writes = 0;
  @override
  Future<List<Book>> load() async {
    if (failLoad) throw const FormatException('Invalid stored data');
    return List.of(value);
  }

  void _beforeSave() {
    if (failSave) throw StateError('Storage unavailable');
    writes++;
  }

  @override
  Future<Book> add(String title, String author) async {
    _beforeSave();
    final book = Book(
      id: '$writes',
      title: title,
      author: author,
      status: ReadingStatus.planned,
      createdAt: DateTime(2026, 12, 8),
    );
    value.insert(0, book);
    return book;
  }

  @override
  Future<Book> changeStatus(String id, ReadingStatus status) async {
    _beforeSave();
    final i = value.indexWhere((book) => book.id == id);
    return value[i] = value[i].withStatus(status);
  }

  @override
  Future<void> delete(String id) async {
    _beforeSave();
    value.removeWhere((book) => book.id == id);
  }
}

const reader = Account(id: 'test-reader', login: 'reader');

class MemoryAuthStore implements AuthStore {
  MemoryAuthStore([this.account]);

  Account? account;
  bool failLoad = false;
  bool failSignOut = false;
  int attempts = 0;

  @override
  Future<Account?> currentAccount() async {
    if (failLoad) throw StateError('Server unavailable');
    return account;
  }

  @override
  Future<Account> signIn(
    String login,
    String password, {
    required bool register,
  }) async {
    attempts++;
    if (password != 'example-password' && !register) {
      throw const ApiFailure('invalid_credentials');
    }
    return account = Account(id: login, login: login);
  }

  @override
  Future<void> signOut(Account account) async {
    if (failSignOut) throw StateError('Server unavailable');
    this.account = null;
  }
}
