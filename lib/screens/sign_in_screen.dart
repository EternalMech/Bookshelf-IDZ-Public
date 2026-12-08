import 'package:flutter/material.dart';

import '../data/auth_store.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key, required this.onSubmit});

  final Future<void> Function(String login, String password, bool register)
  onSubmit;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _form = GlobalKey<FormState>();
  final _login = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  bool _register = false;
  String? _error;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  void _clearError(String _) {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await widget.onSubmit(_login.text.trim(), _password.text, _register);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = error is ApiFailure
            ? error.authMessage
            : 'Не удалось связаться с сервером. Попробуйте ещё раз.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFE4E7E0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F2EB),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Icon(
                                Icons.auto_stories_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Между строк',
                          style: theme.textTheme.headlineLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _register
                              ? 'Создайте аккаунт для своей книжной полки.'
                              : 'Войдите, чтобы открыть книжную полку.',
                        ),
                        const SizedBox(height: 24),
                        TextFormField(
                          controller: _login,
                          enabled: !_submitting,
                          decoration: const InputDecoration(labelText: 'Логин'),
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.next,
                          autovalidateMode:
                              AutovalidateMode.onUserInteractionIfError,
                          validator: (value) {
                            final login = (value ?? '').trim();
                            if (login.isEmpty) return 'Введите логин';
                            if (_register &&
                                !RegExp(
                                  r'^[a-zA-Z0-9_]{3,24}$',
                                ).hasMatch(login)) {
                              return '3–24 латинские буквы, цифры или _';
                            }
                            return null;
                          },
                          onChanged: _clearError,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          enabled: !_submitting,
                          decoration: const InputDecoration(
                            labelText: 'Пароль',
                          ),
                          obscureText: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          textInputAction: TextInputAction.done,
                          autovalidateMode:
                              AutovalidateMode.onUserInteractionIfError,
                          validator: (value) {
                            final length = (value ?? '').length;
                            if (length == 0) return 'Введите пароль';
                            if (length > 128 || (_register && length < 12)) {
                              return 'От 12 до 128 символов';
                            }
                            return null;
                          },
                          onChanged: _clearError,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _submitting ? null : _submit,
                          child: Text(
                            _submitting
                                ? (_register ? 'Создаём аккаунт…' : 'Входим…')
                                : (_register ? 'Зарегистрироваться' : 'Войти'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _submitting
                              ? null
                              : () {
                                  _form.currentState!.reset();
                                  _password.clear();
                                  setState(() {
                                    _register = !_register;
                                    _error = null;
                                  });
                                },
                          child: Text(
                            _register
                                ? 'Уже есть аккаунт? Войти'
                                : 'Создать аккаунт',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
