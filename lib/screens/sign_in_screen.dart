import 'package:flutter/material.dart';

import '../data/auth_store.dart';
import '../reading_theme.dart';
import '../lakeside.dart';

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
  bool _show = false;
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
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 860;
          final art = ClipRRect(
            borderRadius: BorderRadius.circular(wide ? 28 : 20),
            child: Lakeside(panorama: !wide),
          );
          final form = Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 390),
              child: _fields(context),
            ),
          );
          if (!wide) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Wordmark(),
                  const SizedBox(height: 22),
                  if (box.maxHeight > 650) ...[
                    SizedBox(
                      height: box.maxHeight > 780 ? 168 : 108,
                      child: art,
                    ),
                    const SizedBox(height: 32),
                  ],
                  if (box.maxHeight <= 650) const SizedBox(height: 24),
                  form,
                ],
              ),
            );
          }
          return Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: box.maxWidth * .046,
                        vertical: 38,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Wordmark(),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: form,
                          ),
                          const SizedBox(height: 38),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 22, 22, 22),
                  child: SizedBox.expand(child: art),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
  Widget _fields(BuildContext context) {
    final theme = Theme.of(context);
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _register ? 'Новый аккаунт' : 'С возвращением',
              style: serif(44),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _register
                ? 'Создайте свою личную книжную полку.'
                : 'Войдите, чтобы открыть свою книжную полку.',
          ),
          const SizedBox(height: 32),
          TextFormField(
            controller: _login,
            enabled: !_submitting,
            decoration: const InputDecoration(
              labelText: 'Логин',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 21),
            ),
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.next,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
            validator: (value) {
              final login = (value ?? '').trim();
              if (login.isEmpty) return 'Введите логин';
              if (_register &&
                  !RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(login)) {
                return '3–24 латинские буквы, цифры или _';
              }
              return null;
            },
            onChanged: _clearError,
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _password,
            enabled: !_submitting,
            decoration: InputDecoration(
              labelText: 'Пароль',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                tooltip: _show ? 'Скрыть пароль' : 'Показать пароль',
                onPressed: () => setState(() => _show = !_show),
                icon: Icon(
                  _show
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
              ),
            ),
            obscureText: !_show,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            autovalidateMode: AutovalidateMode.onUserInteractionIfError,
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

          if (_register)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Text(
                'Логин: 3–24 латинские буквы, цифры или _. Пароль: от 12 до 128 символов.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    _submitting
                        ? (_register ? 'Создаём аккаунт…' : 'Входим…')
                        : (_register ? 'Зарегистрироваться' : 'Войти'),
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(Icons.arrow_forward_rounded, size: 19),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (!_register)
                const Text('Нет аккаунта?', style: TextStyle(fontSize: 14)),
              TextButton(
                onPressed: _submitting
                    ? null
                    : () {
                        _form.currentState!.reset();
                        _password.clear();
                        setState(() {
                          _register = !_register;
                          _show = false;
                          _error = null;
                        });
                      },
                child: Text(
                  _register ? 'Уже есть аккаунт? Войти' : 'Создать аккаунт',
                  style: const TextStyle(
                    color: clay,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
