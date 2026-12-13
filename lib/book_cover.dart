import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'models/book.dart';
import 'reading_theme.dart';

const _editions = [
  (0xffe6e5d6, 0xff26473c, 0xffffedc6, 0xffdba854),
  (0xffede1d4, 0xffae4c31, 0xfffff1d8, 0xffe7ac6b),
  (0xffdfe5e6, 0xff364f68, 0xfff9ead2, 0xffa4beb9),
  (0xffede4cd, 0xffe3bd68, 0xff422f24, 0xff975636),
  (0xffe5ded4, 0xff795061, 0xfffceccc, 0xffdca89b),
  (0xffe6e6d6, 0xff91a384, 0xff1e3528, 0xfff2d594),
];

class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.book, this.lifted = false});
  final bool lifted;
  final Book book;
  @override
  Widget build(BuildContext context) {
    final i = book.palette.abs() % _editions.length;
    final (bg, cloth, type, accent) = _editions[i];
    final color = Color(type);
    return ExcludeSemantics(
      child: ColoredBox(
        color: Color(bg),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 19, horizontal: 12),
          child: FittedBox(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              transformAlignment: Alignment.center,
              transform: lifted && !MediaQuery.disableAnimationsOf(context)
                  ? (Matrix4.identity()
                      ..setEntry(3, 2, .001)
                      ..translateByDouble(0, -5, 0, 1)
                      ..rotateY(-.21)
                      ..rotateZ(-.04)
                      ..scaleByDouble(1.055, 1.055, 1, 1))
                  : Matrix4.identity(),
              width: 132,
              height: 184,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Color(cloth),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(3),
                  right: Radius.circular(6),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0x371e160e),
                    offset: lifted ? const Offset(10, 15) : const Offset(6, 10),
                    blurRadius: lifted ? 18 : 11,
                  ),
                  const BoxShadow(
                    color: Color(0x441e160e),
                    offset: Offset(1, 2),
                    blurRadius: 2,
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _Print(i, color, Color(accent)),
                    ),
                  ),
                  Positioned(
                    top: 16,
                    left: 15,
                    right: 10,
                    child: Text(
                      book.author.toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 7,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.1,
                        color: color,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 41,
                    left: 12,
                    right: 8,
                    height: 60,
                    child: Text(
                      book.title,
                      maxLines: 3,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: serif(
                        book.title.length > 20 ? 15 : 17,
                        color: color,
                      ),
                    ),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0x55000000),
                            Color(0x23FFFFFF),
                            Color(0x38000000),
                            Color(0x15FFFFFF),
                            Colors.transparent,
                          ],
                          stops: [0, .025, .052, .075, .15],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Print extends CustomPainter {
  const _Print(this.style, this.inkColor, this.accent);
  final int style;
  final Color inkColor, accent;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(69, 137);
    final solid = Paint()..color = accent;
    final pen = Paint()
      ..color = inkColor
      ..strokeWidth = .85
      ..style = PaintingStyle.stroke;
    switch (style) {
      case 0:
        canvas.drawCircle(const Offset(0, 39), 43, solid);
        for (final o in [
          const Offset(-29, -22),
          const Offset(11, -27),
          const Offset(35, -3),
          const Offset(-8, -9),
        ]) {
          canvas.drawLine(o - const Offset(0, 5), o + const Offset(0, 5), pen);
          canvas.drawLine(o - const Offset(4, 0), o + const Offset(4, 0), pen);
        }
        canvas.drawOval(
          Rect.fromCenter(center: const Offset(0, 33), width: 116, height: 19),
          pen,
        );
      case 1:
        for (int i = 0; i < 8; i++) {
          canvas.drawOval(
            Rect.fromCenter(center: Offset.zero, width: 90, height: 33),
            pen,
          );
          canvas.rotate(math.pi / 8);
        }
        canvas.drawCircle(Offset.zero, 9, solid);
      case 2:
        canvas.drawCircle(const Offset(16, -12), 21, solid);
        for (int i = 0; i < 13; i++) {
          final y = 3.0 + i * 4;
          canvas.drawPath(
            Path()
              ..moveTo(-74, y)
              ..cubicTo(-32, y - 34, 2, y + 26, 70, y - 8),
            pen,
          );
        }
      case 3:
        for (int i = 0; i < 12; i++) {
          canvas.drawOval(
            Rect.fromLTWH(-8, -38, 16, 38),
            i.isEven ? solid : pen,
          );
          canvas.rotate(math.pi / 6);
        }
        canvas.drawCircle(Offset.zero, 8, solid..color = inkColor);
      case 4:
        for (int i = 0; i < 10; i++) {
          canvas.drawArc(
            Rect.fromCircle(center: const Offset(0, 17), radius: 12 + i * 4),
            math.pi,
            math.pi,
            false,
            pen,
          );
        }
        canvas.drawCircle(const Offset(0, 17), 10, solid);
      default:
        for (int i = 0; i < 24; i++) {
          canvas.drawLine(Offset.zero, const Offset(0, -29), pen);
          canvas.drawCircle(const Offset(0, -32), 2, solid);
          canvas.rotate(math.pi / 12);
        }
        canvas.drawLine(Offset.zero, const Offset(0, 47), pen);
    }
  }

  @override
  bool shouldRepaint(_Print old) => old.style != style;
}
