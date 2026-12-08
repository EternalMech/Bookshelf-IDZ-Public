import 'package:bookshelf_idz/main.dart';
import 'package:bookshelf_idz/models/book.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Finder get login => find.widgetWithText(TextFormField, 'Логин');
Finder get password => find.widgetWithText(TextFormField, 'Пароль');

void main() {
  testWidgets('empty and invalid credentials do not open the shelf', (
    tester,
  ) async {
    final auth = MemoryAuthStore();
    await tester.pumpWidget(
      BookshelfApp(authStore: auth, booksFor: (_, _) => MemoryBookStore()),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(
            find.descendant(of: password, matching: find.byType(TextField)),
          )
          .obscureText,
      isTrue,
    );
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(find.text('Введите логин'), findsOneWidget);
    expect(find.text('Введите пароль'), findsOneWidget);
    expect(auth.attempts, 0);

    await tester.enterText(login, 'reader');
    await tester.enterText(password, 'wrong');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(find.text('Неверный логин или пароль.'), findsOneWidget);
    expect(find.text('Моя книжная полка'), findsNothing);

    await tester.enterText(password, 'example-password');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Моя книжная полка'), findsOneWidget);
  });

  testWidgets('registration and account switch use separate stores', (
    tester,
  ) async {
    final book = exampleBooks().first;
    final auth = MemoryAuthStore();
    final a = MemoryBookStore([book]);
    final b = MemoryBookStore();
    await tester.pumpWidget(
      BookshelfApp(
        authStore: auth,
        booksFor: (user, _) => user.login == 'reader' ? a : b,
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(login, 'reader');
    await tester.enterText(password, 'example-password');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();
    expect(find.text(book.title), findsWidgets);

    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();
    expect(find.text('Войти'), findsOneWidget);
    await tester.tap(find.text('Создать аккаунт'));
    await tester.pumpAndSettle();
    await tester.enterText(login, 'another_reader');
    await tester.enterText(password, 'short');
    await tester.tap(find.text('Зарегистрироваться'));
    await tester.pumpAndSettle();
    expect(find.text('От 12 до 128 символов'), findsOneWidget);

    await tester.enterText(password, 'another-example-password');
    await tester.tap(find.text('Зарегистрироваться'));
    await tester.pumpAndSettle();
    expect(find.text('Моя книжная полка'), findsOneWidget);
    expect(find.text(book.title), findsNothing);
    expect(a.value.single, book);
  });

  testWidgets('restores a server session and handles sign-out failure', (
    tester,
  ) async {
    final auth = MemoryAuthStore(reader)..failLoad = true;
    await tester.pumpWidget(
      BookshelfApp(authStore: auth, booksFor: (_, _) => MemoryBookStore()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Повторить'), findsOneWidget);
    auth.failLoad = false;
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Моя книжная полка'), findsOneWidget);
    auth.failSignOut = true;
    await tester.tap(find.text('Выйти'));
    await tester.pumpAndSettle();
    expect(find.text('Моя книжная полка'), findsOneWidget);
    expect(find.textContaining('Не удалось выйти'), findsOneWidget);
  });
}
