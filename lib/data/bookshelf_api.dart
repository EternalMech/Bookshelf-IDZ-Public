import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book.dart';
import 'auth_store.dart';
import 'book_store.dart';

class BookshelfApi implements AuthStore {
  BookshelfApi(this._client);

  final http.Client _client;

  Future<Map<String, dynamic>> _request(
    String method,
    String path, [
    Map<String, Object>? body,
  ]) async {
    final request = http.Request(method, Uri.base.resolve('/api/$path'))
      ..followRedirects = false;
    if (body != null) {
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      request.body = jsonEncode(body);
    }
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode == 204) return {};
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode >= 200 && response.statusCode < 300) return data;
    throw ApiFailure(data['error'] as String? ?? 'server_error');
  }

  @override
  Future<Account?> currentAccount() async {
    final data = await _request('GET', 'session');
    final user = data['user'] as Map<String, dynamic>?;
    return user == null ? null : Account.fromJson(user);
  }

  @override
  Future<Account> signIn(
    String login,
    String password, {
    required bool register,
  }) async {
    final route = register ? 'auth/register' : 'auth/login';
    final data = await _request('POST', route, {
      'login': login,
      'password': password,
    });
    return Account.fromJson(data['user'] as Map<String, dynamic>);
  }

  @override
  Future<void> signOut(Account account) async {
    await _request('POST', 'users/${account.id}/logout', {});
  }

  BookStore booksFor(Account account, void Function() onSessionLost) =>
      _ApiBookStore(this, account, onSessionLost);
}

class _ApiBookStore implements BookStore {
  _ApiBookStore(this._api, this._account, this._onSessionLost);

  final BookshelfApi _api;
  final Account _account;
  final void Function() _onSessionLost;

  Future<Map<String, dynamic>> _bookRequest(
    String method, {
    String? id,
    Map<String, Object>? body,
  }) async {
    final suffix = id == null ? '' : '/${Uri.encodeComponent(id)}';
    try {
      return await _api._request(
        method,
        'users/${_account.id}/books$suffix',
        body,
      );
    } on ApiFailure catch (error) {
      if (error.code == 'session_required') _onSessionLost();
      rethrow;
    }
  }

  @override
  Future<List<Book>> load() async {
    final data = await _bookRequest('GET');
    return (data['books'] as List<dynamic>)
        .map((item) => Book.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Book> add(String title, String author) async => Book.fromJson(
    await _bookRequest('POST', body: {'title': title, 'author': author}),
  );

  @override
  Future<Book> changeStatus(String id, ReadingStatus status) async =>
      Book.fromJson(
        await _bookRequest('PATCH', id: id, body: {'status': status.name}),
      );

  @override
  Future<void> delete(String id) async {
    await _bookRequest('DELETE', id: id);
  }
}
