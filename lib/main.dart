import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:http/http.dart' as http;

import 'data/auth_store.dart';
import 'data/book_store.dart';
import 'data/bookshelf_api.dart';
import 'reading_theme.dart';
import 'screens/bookshelf_screen.dart';
import 'screens/sign_in_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final api = BookshelfApi(http.Client());
  runApp(BookshelfApp(authStore: api, booksFor: api.booksFor));
}

class BookshelfApp extends StatefulWidget {
  const BookshelfApp({
    super.key,
    required this.authStore,
    required this.booksFor,
  });
  final AuthStore authStore;
  final BookStore Function(Account account, void Function() onSessionLost)
  booksFor;

  @override
  State<BookshelfApp> createState() => _BookshelfAppState();
}

class _BookshelfAppState extends State<BookshelfApp> {
  late final SemanticsHandle _semantics;
  late Future<Account?> _storedSession;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _semantics = SemanticsBinding.instance.ensureSemantics();
    _storedSession = widget.authStore.currentAccount();
  }

  @override
  void dispose() {
    _semantics.dispose();
    super.dispose();
  }

  void _showAccount(Account? account) {
    if (!mounted) return;
    setState(() {
      _revision++;
      _storedSession = SynchronousFuture(account);
    });
  }

  Future<void> _signOut(Account account) async {
    try {
      await widget.authStore.signOut(account);
    } on ApiFailure catch (error) {
      if (error.code != 'session_required') rethrow;
      if (mounted) _retrySessionLoad();
      return;
    }
    _showAccount(null);
  }

  void _retrySessionLoad() {
    final session = widget.authStore.currentAccount();
    setState(() {
      _revision++;
      _storedSession = session;
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Между строк — книжная полка',
    debugShowCheckedModeBanner: false,
    theme: readingTheme(),
    home: FutureBuilder<Account?>(
      future: _storedSession,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(semanticsLabel: 'Загрузка'),
            ),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Не удалось связаться с сервером. Попробуйте ещё раз.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _retrySessionLoad,
                      child: const Text('Повторить'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final account = snapshot.data;
        if (account != null) {
          final revision = _revision;
          return Navigator(
            key: ValueKey((account.id, revision)),
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => BookshelfScreen(
                login: account.login,
                store: widget.booksFor(account, () {
                  if (mounted && revision == _revision) _retrySessionLoad();
                }),
                onSignOut: () => _signOut(account),
              ),
            ),
          );
        }
        return SignInScreen(
          onSubmit: (login, password, register) async {
            final account = await widget.authStore.signIn(
              login,
              password,
              register: register,
            );
            _showAccount(account);
          },
        );
      },
    ),
  );
}
