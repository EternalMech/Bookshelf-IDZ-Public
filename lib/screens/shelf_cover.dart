import 'package:flutter/material.dart';
import '../book_cover.dart';
import '../models/book.dart';
import '../reading_theme.dart';

class ShelfCover extends StatefulWidget {
  const ShelfCover({super.key, required this.book, required this.onStatus});
  final Book book;
  final ValueChanged<ReadingStatus>? onStatus;

  @override
  State<ShelfCover> createState() => _ShelfCoverState();
}

class _ShelfCoverState extends State<ShelfCover> {
  bool hover = false, focus = false, pressed = false;

  Future<void> _open() async {
    final book = widget.book;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final selected = await showGeneralDialog<ReadingStatus>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Закрыть книгу',
      barrierColor: const Color(0x9921241c),
      transitionDuration: reduced
          ? Duration.zero
          : const Duration(milliseconds: 390),
      pageBuilder: (context, animation, _) =>
          _BookSpread(book: book, animation: animation),
      transitionBuilder: (_, animation, _, child) {
        final progress = animation.drive(
          CurveTween(curve: Curves.easeOutCubic),
        );
        return FadeTransition(
          opacity: progress,
          child: ScaleTransition(
            scale: Tween(begin: .91, end: 1.0).animate(progress),
            child: child,
          ),
        );
      },
    );
    if (mounted &&
        widget.book.id == book.id &&
        selected != null &&
        selected != book.status) {
      widget.onStatus?.call(selected);
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: 'Открыть книгу: ${widget.book.title}',
    button: true,
    child: InkWell(
      onHover: (value) => setState(() => hover = value),
      onFocusChange: (value) => setState(() => focus = value),
      onHighlightChanged: (value) => setState(() => pressed = value),
      onTap: widget.onStatus == null ? null : _open,
      child: Stack(
        fit: StackFit.expand,
        children: [
          BookCover(book: widget.book, lifted: hover || focus || pressed),
          if (focus)
            const DecoratedBox(
              decoration: BoxDecoration(
                border: Border.fromBorderSide(
                  BorderSide(color: green, width: 2),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _BookSpread extends StatelessWidget {
  const _BookSpread({required this.book, required this.animation});
  final Book book;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 620;
    final date = book.createdAt.toLocal();
    const months = [
      'января',
      'февраля',
      'марта',
      'апреля',
      'мая',
      'июня',
      'июля',
      'августа',
      'сентября',
      'октября',
      'ноября',
      'декабря',
    ];
    final details = Padding(
      padding: EdgeInsets.fromLTRB(26, compact ? 22 : 54, 26, 30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            book.title,
            style: serif(compact ? 27 : 32),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            book.author,
            style: const TextStyle(color: muted, fontSize: 16),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(width: 44, child: Divider(color: line)),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(Icons.auto_stories_outlined, color: clay, size: 20),
              ),
              SizedBox(width: 44, child: Divider(color: line)),
            ],
          ),
          const SizedBox(height: 20),
          for (final status in ReadingStatus.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Semantics(
                selected: book.status == status,
                child: TextButton(
                  style: TextButton.styleFrom(
                    backgroundColor: book.status == status ? green : paper,
                    foregroundColor: book.status == status ? cream : green,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  onPressed: () => Navigator.pop(context, status),
                  child: Row(
                    children: [
                      const SizedBox(width: 8),
                      Icon(switch (status) {
                        ReadingStatus.planned => Icons.bookmark_border_rounded,
                        ReadingStatus.reading => Icons.menu_book_rounded,
                        ReadingStatus.finished => Icons.task_alt_rounded,
                      }, size: 18),
                      const SizedBox(width: 10),
                      Expanded(child: Text(status.label)),
                      if (book.status == status)
                        const Icon(Icons.check_rounded, size: 18),
                      const SizedBox(width: 6),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            'На полке с ${date.day} ${months[date.month - 1]} ${date.year}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 12),
          ),
        ],
      ),
    );

    const corners = Radius.circular(16);
    final cover = BookCover(book: book);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      constraints: BoxConstraints(maxWidth: compact ? 390 : 740),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Stack(
        children: [
          SingleChildScrollView(
            child: compact
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: ColoredBox(
                      color: cream,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(height: 210, child: cover),
                          details,
                        ],
                      ),
                    ),
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: AnimatedBuilder(
                                  animation: animation,
                                  builder: (_, child) => Transform(
                                    alignment: Alignment.centerRight,
                                    transform: Matrix4.identity()
                                      ..setEntry(3, 2, .0009)
                                      ..rotateY(
                                        1.48 *
                                            (1 -
                                                Curves.easeOutCubic.transform(
                                                  animation.value,
                                                )),
                                      ),
                                    child: child,
                                  ),
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.horizontal(
                                      left: corners,
                                    ),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        cover,
                                        const DecoratedBox(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.transparent,
                                                Color(0x28271808),
                                                Color(0x52271808),
                                              ],
                                              stops: [.86, .98, 1],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              borderRadius: BorderRadius.horizontal(
                                right: corners,
                              ),
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xffdccfb8),
                                  Color(0xfff6f0e2),
                                  cream,
                                ],
                                stops: [0, .035, .15],
                              ),
                            ),
                            child: details,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
          Positioned(
            top: 6,
            right: 6,
            child: IconButton(
              tooltip: 'Закрыть книгу',
              style: IconButton.styleFrom(
                backgroundColor: cream,
                foregroundColor: green,
              ),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
