import 'package:flutter/material.dart';

import '../bookshelf_controller.dart';
import '../data/book_store.dart';
import '../models/book.dart';

import '../lakeside.dart';
import '../reading_theme.dart';
import 'shelf_cover.dart';

class BookshelfScreen extends StatefulWidget {
  const BookshelfScreen({
    super.key,
    required this.store,
    required this.onSignOut,
    required this.login,
  });
  final BookStore store;
  final Future<void> Function() onSignOut;
  final String login;
  @override
  State<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends State<BookshelfScreen> {
  late final BookshelfController controller;
  final search = TextEditingController();
  bool _signingOut = false;

  @override
  void initState() {
    super.initState();
    controller = BookshelfController(widget.store)..initialize();
  }

  @override
  void dispose() {
    controller.dispose();
    search.dispose();
    super.dispose();
  }

  Future<void> _signOut() async {
    if (_signingOut || controller.saving) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    setState(() => _signingOut = true);
    try {
      await widget.onSignOut();
    } catch (_) {
      if (!mounted) return;
      setState(() => _signingOut = false);
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось выйти. Попробуйте ещё раз.')),
      );
    }
  }

  Future<void> addBook() async {
    final added = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      barrierDismissible: false,
      builder: (_) => _AddBookDialog(onSave: controller.addBook),
    );
    if (!mounted || added != true) return;
    search.clear();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Книга добавлена на полку')));
  }

  Future<void> changeStatus(Book book, ReadingStatus status) async {
    final ok = await controller.changeStatus(book, status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '«${book.title}»: ${status.label.toLowerCase()}'
              : 'Не удалось сохранить. Изменения не применены. Попробуйте ещё раз.',
        ),
      ),
    );
  }

  Future<void> deleteBook(Book book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text('Убрать книгу с полки?'),
        content: Text('«${book.title}» будет удалена из вашего списка.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Оставить'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final ok = await controller.deleteBook(book);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Книга удалена'
              : 'Не удалось удалить книгу. Попробуйте ещё раз.',
        ),
      ),
    );
  }

  bool _list = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => LayoutBuilder(
          builder: (context, box) {
            final compact = box.maxWidth < 890;
            final visible = controller.visibleBooks;
            final gutter = compact ? 18.0 : 40.0;
            final inset = ((box.maxWidth - 1200) / 2).clamp(
              gutter,
              double.infinity,
            );
            final space = box.maxWidth - inset * 2;
            final columns = space >= 1080
                ? 4
                : space >= 790
                ? 3
                : space >= 490
                ? 2
                : 1;
            final asList = _list || columns == 1;
            final error = controller.loadFailed;
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: inset,
                      vertical: compact ? 13 : 18,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: line)),
                    ),
                    child: Row(
                      children: [
                        const Expanded(flex: 2, child: Wordmark()),
                        if (!compact) ...[
                          SizedBox(
                            width: (space * .31).clamp(218.0, 340.0),
                            child: _searchField(),
                          ),
                          const Spacer(),
                          CircleAvatar(
                            backgroundColor: const Color(0xffe6e9d8),
                            radius: 18,
                            child: Text(
                              widget.login.substring(0, 1).toUpperCase(),
                              style: serif(18, color: green),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: space * .14),
                            child: Text(
                              controller.saving ? 'Сохраняем…' : widget.login,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 14, color: ink),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const SizedBox(
                            height: 22,
                            child: VerticalDivider(color: line),
                          ),
                        ],
                        TextButton.icon(
                          onPressed: _signingOut || controller.saving
                              ? null
                              : _signOut,
                          icon: const Icon(Icons.logout_rounded, size: 17),
                          label: Text(_signingOut ? 'Выходим…' : 'Выйти'),
                        ),
                      ],
                    ),
                  ),
                ),
                if (controller.loading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (error)
                  SliverToBoxAdapter(
                    child: _EmptyState(
                      title: 'Не удалось открыть полку',
                      description:
                          'Сервер пока недоступен. Попробуйте загрузить полку ещё раз.',
                      icon: Icons.cloud_off_rounded,
                      action: 'Повторить',
                      onAction: controller.initialize,
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      inset,
                      compact ? 20 : 32,
                      inset,
                      22,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _hero(compact, space),
                          if (compact) ...[
                            const SizedBox(height: 18),
                            _searchField(),
                          ],
                          SizedBox(height: compact ? 12 : 22),
                          Row(
                            children: [
                              Expanded(
                                child: Wrap(
                                  runSpacing: 4,
                                  children: [
                                    _chip(
                                      null,
                                      'Все книги',
                                      controller.books.length,
                                    ),
                                    for (final status in ReadingStatus.values)
                                      _chip(
                                        status,
                                        status.label,
                                        controller.count(status),
                                      ),
                                  ],
                                ),
                              ),
                              if (columns > 1) ...[
                                const SizedBox(width: 12),
                                _viewButton(
                                  false,
                                  Icons.grid_view_rounded,
                                  'Плитка',
                                ),
                                _viewButton(
                                  true,
                                  Icons.view_agenda_outlined,
                                  'Список',
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (visible.isEmpty)
                    SliverToBoxAdapter(
                      child: _EmptyState(
                        title: controller.books.isEmpty
                            ? 'Ваша история начинается здесь'
                            : 'Книги не найдены',
                        description: controller.books.isEmpty
                            ? 'Добавьте первую книгу — название и автора.'
                            : 'Попробуйте другой запрос или выберите все книги.',
                        icon: controller.books.isEmpty
                            ? Icons.auto_stories_outlined
                            : Icons.search_rounded,
                        action: controller.books.isEmpty
                            ? 'Добавить первую книгу'
                            : 'Сбросить фильтры',
                        onAction: () {
                          if (controller.books.isEmpty) {
                            addBook();
                          } else {
                            search.clear();
                            controller.clearFilters();
                          }
                        },
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(inset, 0, inset, 44),
                      sliver: SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: asList ? 1 : columns,
                          mainAxisExtent: asList ? 190 : 386,
                          mainAxisSpacing: asList ? 14 : 24,
                          crossAxisSpacing: 22,
                        ),
                        itemCount: visible.length,
                        itemBuilder: (context, index) {
                          final book = visible[index];
                          return _BookCard(
                            key: ValueKey(book.id),
                            book: book,
                            asList: asList,
                            busy: controller.saving,
                            onStatus: (s) => changeStatus(book, s),
                            onDelete: () => deleteBook(book),
                          );
                        },
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _searchField() => TextField(
    controller: search,
    onChanged: controller.setSearch,
    decoration: InputDecoration(
      hintText: 'Название книги или автор',
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
      prefixIcon: const Icon(Icons.search_rounded, size: 21),
      suffixIcon: search.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Очистить поиск',
              onPressed: () {
                search.clear();
                controller.setSearch('');
              },
              icon: const Icon(Icons.close, size: 18),
            ),
    ),
  );

  Widget _hero(bool compact, double space) {
    final tiny = space < 480;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: ColoredBox(
        color: const Color(0xffefe7d5),
        child: Stack(
          children: [
            Positioned.fill(
              left: tiny ? space * .45 : space * .36,
              child: const Lakeside(panorama: true),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: const [
                      Color(0xffefe7d5),
                      Color(0xffefe7d5),
                      Color(0x00efe7d5),
                    ],
                    stops: [0, tiny ? 0.45 : 0.41, tiny ? 0.93 : 0.7],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(compact ? 20 : 34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: tiny ? space * .59 : space * .71,
                    child: Text(
                      'Моя книжная полка',
                      style: serif(
                        tiny
                            ? 30
                            : space < 820
                            ? 33
                            : 48,
                      ),
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Всего книг: ${controller.books.length}    ·    Сейчас читаю: ${controller.count(ReadingStatus.reading)}    ·    Прочитано: ${controller.count(ReadingStatus.finished)}',
                      style: const TextStyle(
                        color: Color(0xff5d584b),
                        fontSize: 14,
                      ),
                    ),
                  ],
                  SizedBox(height: compact ? 18 : 26),
                  FilledButton.icon(
                    onPressed: controller.saving ? null : addBook,
                    icon: const Icon(Icons.add, size: 20),
                    label: const Text('Добавить книгу'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _viewButton(bool list, IconData icon, String name) => IconButton(
    tooltip: name,
    isSelected: list == _list,
    onPressed: () => setState(() => _list = list),
    style: IconButton.styleFrom(
      backgroundColor: list == _list
          ? const Color(0xffe1e6d6)
          : Colors.transparent,
      foregroundColor: list == _list ? green : muted,
    ),
    icon: Icon(icon, size: 20),
  );

  Widget _chip(ReadingStatus? status, String label, int count) {
    final selected = controller.filter == status;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label  $count'),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => controller.setFilter(status),
        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: selected ? cream : ink,
        ),
        shape: const StadiumBorder(),
        side: BorderSide(color: selected ? green : line),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
        selectedColor: green,
        backgroundColor: paper,
      ),
    );
  }
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    super.key,
    required this.book,
    required this.asList,
    required this.busy,
    required this.onDelete,
    required this.onStatus,
  });
  final Book book;
  final bool busy, asList;
  final VoidCallback onDelete;
  final ValueChanged<ReadingStatus> onStatus;
  @override
  Widget build(BuildContext context) {
    final finished = book.status == ReadingStatus.finished;
    final reading = book.status == ReadingStatus.reading;
    final color = reading
        ? clay
        : finished
        ? green
        : muted;
    final cover = ShelfCover(book: book, onStatus: busy ? null : onStatus);
    final details = Expanded(
      child: Padding(
        padding: EdgeInsets.fromLTRB(asList ? 14 : 18, 4, 8, 7),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    book.status.label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Действия: ${book.title}',
                  enabled: !busy,
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    size: 19,
                    color: muted,
                  ),
                  onSelected: (value) {
                    if (value == 'delete') {
                      onDelete();
                    } else {
                      onStatus(ReadingStatus.values.byName(value));
                    }
                  },
                  itemBuilder: (_) => [
                    ...ReadingStatus.values.map(
                      (status) => PopupMenuItem(
                        value: status.name,
                        child: Text(status.label),
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Удалить книгу'),
                    ),
                  ],
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                book.title,
                maxLines: asList ? 2 : 1,
                overflow: TextOverflow.ellipsis,
                style: serif(asList ? 19 : 21),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              book.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: muted),
            ),
            const Spacer(),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                alignment: Alignment.centerLeft,
                disabledForegroundColor: muted,
              ),
              onPressed: busy || finished
                  ? null
                  : () => onStatus(
                      reading ? ReadingStatus.finished : ReadingStatus.reading,
                    ),
              label: Text(
                finished
                    ? 'Прочитано'
                    : reading
                    ? 'Отметить прочитанной'
                    : 'Начать читать',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              icon: Icon(
                finished ? Icons.check_rounded : Icons.arrow_forward_rounded,
                size: 16,
              ),
            ),
          ],
        ),
      ),
    );
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: cream,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: line),
        borderRadius: BorderRadius.circular(20),
      ),
      child: asList
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: (MediaQuery.sizeOf(context).width * .29).clamp(
                    86.0,
                    155.0,
                  ),
                  child: cover,
                ),
                details,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 222, child: cover),
                details,
              ],
            ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.description,
    required this.icon,
    required this.action,
    required this.onAction,
  });
  final String title;
  final String description;
  final IconData icon;
  final String action;
  final VoidCallback onAction;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 16),
      child: Column(
        children: [
          Icon(icon, size: 52, color: green),
          const SizedBox(height: 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Text(
            description,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, height: 1.5),
          ),
          const SizedBox(height: 18),
          OutlinedButton(onPressed: onAction, child: Text(action)),
        ],
      ),
    ),
  );
}

class _AddBookDialog extends StatefulWidget {
  const _AddBookDialog({required this.onSave});
  final Future<bool> Function(String, String) onSave;
  @override
  State<_AddBookDialog> createState() => _AddBookDialogState();
}

class _AddBookDialogState extends State<_AddBookDialog> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final author = TextEditingController();
  bool saving = false;
  String? error;
  @override
  void dispose() {
    title.dispose();
    author.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() {
      saving = true;
      error = null;
    });
    final ok = await widget.onSave(title.text, author.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        saving = false;
        error = 'Не удалось сохранить книгу. Попробуйте ещё раз.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AlertDialog(
      scrollable: true,
      title: const Text('Новая история на полке'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: form,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Добавьте книгу, которую хотите прочитать.'),
              const SizedBox(height: 24),
              TextFormField(
                controller: title,
                autofocus: true,
                enabled: !saving,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Название книги',
                  hintText: 'Например, Маленький принц',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Введите название книги'
                    : null,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: author,
                enabled: !saving,
                maxLength: 80,
                decoration: const InputDecoration(
                  labelText: 'Автор',
                  hintText: 'Имя и фамилия автора',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Введите автора'
                    : null,
                onFieldSubmitted: (_) => submit(),
              ),
              if (error != null)
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: saving ? null : submit,
          child: Text(saving ? 'Сохраняем…' : 'На полку'),
        ),
      ],
    ),
  );
}
