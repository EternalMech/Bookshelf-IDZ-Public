import 'dart:math' as math;
import 'package:flutter/material.dart';

const paper = Color(0xFFFAF7EF);
const cream = Color(0xFFFFFDF8);
const ink = Color(0xFF292C23);
const green = Color(0xFF244737);
const muted = Color(0xFF68695F);
const line = Color(0xFFDEDCD0);
const clay = Color(0xFFB65335);

TextStyle serif(
  double size, {
  Color color = ink,
  FontWeight weight = FontWeight.w500,
}) => TextStyle(
  fontFamily: 'Lora',
  fontSize: size,
  letterSpacing: -size * .036,
  fontWeight: weight,
  height: 1.16,
  color: color,
);

ThemeData readingTheme() {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: line),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: paper,
    colorScheme: ColorScheme.fromSeed(
      seedColor: green,
      primary: green,
      onPrimary: cream,
      onSurface: ink,
      surface: cream,
      onSurfaceVariant: muted,
      outline: line,
    ),
    textTheme: TextTheme(
      headlineLarge: serif(46),
      headlineSmall: serif(29),
      titleLarge: serif(24),
      bodyMedium: const TextStyle(fontSize: 15, color: muted, height: 1.5),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cream,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: green, width: 1.5),
      ),
      errorMaxLines: 2,
      hintStyle: const TextStyle(color: muted, fontSize: 14),
      labelStyle: const TextStyle(fontSize: 15, color: muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 19),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'Manrope',
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: paper,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: serif(28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: cream,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: green,
    ),
  );
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const CustomPaint(size: Size(42, 38), painter: _Mark()),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          'Между строк',
          style: serif(25, weight: FontWeight.w600, color: green),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ],
  );
}

class _Mark extends CustomPainter {
  const _Mark();
  @override
  void paint(Canvas canvas, Size size) {
    final sun = Paint()..color = clay;
    canvas.drawCircle(const Offset(21, 14), 5.5, sun);
    sun
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    for (int i = 0; i < 9; i++) {
      final a = math.pi * (1 + i / 8);
      canvas.drawLine(
        const Offset(21, 14) + Offset.fromDirection(a, 8.5),
        const Offset(21, 14) + Offset.fromDirection(a, i.isEven ? 12 : 10),
        sun,
      );
    }
    for (final side in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(21, 35);
      canvas.scale(side, 1);
      for (final d in [0.0, 5.0, 10.0]) {
        canvas.drawPath(
          Path()
            ..moveTo(0, -d)
            ..quadraticBezierTo(7, -7 - d, 20, -7 - d)
            ..lineTo(20, -10 - d)
            ..quadraticBezierTo(7, -10 - d, 0, -1 - d)
            ..close(),
          Paint()..color = green,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Mark oldDelegate) => false;
}
