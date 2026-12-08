class Account {
  const Account({required this.id, required this.login});

  final String id;
  final String login;

  factory Account.fromJson(Map<String, dynamic> json) =>
      Account(id: json['id'] as String, login: json['login'] as String);
}

abstract interface class AuthStore {
  Future<Account?> currentAccount();
  Future<Account> signIn(
    String login,
    String password, {
    required bool register,
  });
  Future<void> signOut(Account account);
}

class ApiFailure implements Exception {
  const ApiFailure(this.code);

  final String code;

  String get authMessage => switch (code) {
    'invalid_credentials' => 'Неверный логин или пароль.',
    'login_taken' => 'Этот логин уже занят.',
    'invalid_registration' => 'Проверьте логин и пароль.',
    'too_many_attempts' => 'Слишком много попыток. Попробуйте позже.',
    _ => 'Не удалось связаться с сервером. Попробуйте ещё раз.',
  };
}
