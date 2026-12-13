import 'dart:math' as math;
import 'dart:ui' show PointMode;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Original landscape, drawn in layers like a small series of printed covers.
class Lakeside extends StatefulWidget {
  const Lakeside({super.key, this.panorama = false});
  final bool panorama;
  @override
  State<Lakeside> createState() => _LakesideState();
}

class _LakesideState extends State<Lakeside>
    with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 26),
  );
  bool get panorama => widget.panorama;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (kIsWeb && !MediaQuery.disableAnimationsOf(context)) {
      if (!_drift.isAnimating) _drift.repeat();
    } else {
      _drift.stop();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: ClipRect(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = panorama && box.maxWidth > 2.25 * box.maxHeight;
          return FittedBox(
            fit: BoxFit.cover,
            alignment: panorama
                ? const Alignment(0, .15)
                : const Alignment(.15, 0),
            child: SizedBox(
              width: 640,
              height: panorama ? 390 : 780,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(painter: _Landscape(panorama, wide)),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _LakeMotion(panorama, wide, _drift),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

class _Landscape extends CustomPainter {
  const _Landscape(this.panorama, this.wide);
  final bool wide;
  final bool panorama;
  @override
  void paint(Canvas c, Size size) {
    final random = math.Random(24);
    double rnd() => random.nextDouble();
    Paint fill(int color) => Paint()..color = Color(color);
    void shape(Path path, int color) => c.drawPath(path, fill(color));
    void stroke(Path path, int color, [double width = 1]) => c.drawPath(
      path,
      fill(color)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
    void oval(double x, double y, double w, double h, int color) => c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: w, height: h),
      fill(color),
    );
    void box(double x, double y, double w, double h, double r, int color) =>
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h),
            Radius.circular(r),
          ),
          fill(color),
        );
    void tree(double x, double y, double h, double w, int color) {
      c.save();
      c.translate(x, y);
      c.drawRect(
        Rect.fromLTWH(-w * .045, -h * .35, w * .09, h * .35),
        fill(color),
      );
      final p = Path()..moveTo(0, -h);
      for (int i = 1; i <= 80; i++) {
        final t = i / 80;
        final radius =
            w *
            (.4 + rnd() * .12) *
            math.pow(math.sin(t * math.pi), .38) *
            (.55 + .6 * t);
        p.lineTo(radius.toDouble(), h * (.91 * t - 1));
      }
      for (int i = 80; i >= 0; i--) {
        final t = i / 80;
        p.lineTo(
          -w *
              (.44 + rnd() * .1) *
              math.pow(math.sin(t * math.pi), .38) *
              (.55 + .6 * t),
          h * (.91 * t - 1),
        );
      }
      shape(p, color);
      for (int i = 0; i < 42; i++) {
        final t = .15 + rnd() * .7;
        final a = (rnd() - .55) * w * .55;
        stroke(
          Path()
            ..moveTo(a, -h * t)
            ..relativeLineTo(a * .32, -rnd() * h * .12),
          0x38efd6a5,
          1.3,
        );
      }
      c.restore();
    }

    if (panorama) c.translate(0, -113);
    c.drawRect(
      const Rect.fromLTWH(0, 0, 640, 780),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xffdfb998), Color(0xfffae7bc), Color(0xfff9d496)],
          stops: [0, .38, 1],
        ).createShader(const Rect.fromLTWH(0, 0, 640, 520)),
    );
    final sy = wide
        ? 274.0
        : panorama
        ? 233.0
        : 209.0;
    final diameter = wide
        ? 77.0
        : panorama
        ? 120.0
        : 166.0;
    oval(377, sy, diameter, diameter, 0xffd9754a);
    for (final (x, y, w) in [
      (12.0, 170.0, 210.0),
      (397.0, 259.0, 230.0),
      (110.0, 286.0, 202.0),
      (480.0, 122.0, 126.0),
    ]) {
      shape(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(x + w * .16, y - 4, x + w * .24, y - 6)
          ..cubicTo(
            x + w * .42,
            y - 20,
            x + w * .52,
            y - 12,
            x + w * .66,
            y - 9,
          )
          ..lineTo(x + w, y)
          ..close(),
        0x76fff4ce,
      );
    }
    c.save();
    if (wide) {
      c.translate(20, 99);
    }
    for (final (x, y, w) in [
      (226.0, 173.0, 17.0),
      (266.0, 145.0, 11.0),
      (249.0, 194.0, 8.0),
    ]) {
      stroke(
        Path()
          ..moveTo(x - w, y - 5)
          ..quadraticBezierTo(x - 3, y - 5, x, y + 3)
          ..quadraticBezierTo(x + 3, y - 3, x + w, y - 7),
        0xff514636,
        2,
      );
    }
    c.restore();
    shape(
      Path()
        ..moveTo(0, 270)
        ..lineTo(78, 241)
        ..lineTo(166, 286)
        ..lineTo(267, 263)
        ..lineTo(359, 307)
        ..lineTo(502, 248)
        ..lineTo(640, 312)
        ..lineTo(640, 415)
        ..lineTo(0, 415),
      0xffc7ad85,
    );
    shape(
      Path()
        ..moveTo(0, 265)
        ..cubicTo(105, 235, 219, 362, 363, 312)
        ..quadraticBezierTo(560, 244, 640, 232)
        ..lineTo(640, 450)
        ..lineTo(0, 450),
      0xff939c7d,
    );
    shape(
      Path()
        ..moveTo(0, 271)
        ..cubicTo(108, 278, 214, 317, 330, 363)
        ..lineTo(0, 400),
      0xff687d67,
    );
    shape(
      Path()
        ..moveTo(640, 246)
        ..quadraticBezierTo(557, 284, 491, 324)
        ..lineTo(385, 365)
        ..lineTo(640, 389),
      0xff536c5c,
    );
    box(0, 360, 640, 240, 0, 0xff9cae98);
    for (int i = 0; i < 190; i++) {
      final y = 362 + rnd() * 174;
      box(rnd() * 640, y, 4 + rnd() * 64, .5 + rnd() * 1.7, 1, 0x68f7e7b9);
      if (i % 3 == 0) {
        box(
          370 + (rnd() - .5) * (y - 290),
          y,
          6 + rnd() * 47,
          1.6,
          1,
          0xbfffe7b4,
        );
      }
    }
    shape(
      Path()
        ..moveTo(0, 320)
        ..quadraticBezierTo(110, 359, 280, 393)
        ..lineTo(0, 408),
      0xff586c4b,
    );
    shape(
      Path()
        ..moveTo(640, 328)
        ..quadraticBezierTo(560, 357, 461, 384)
        ..lineTo(640, 386),
      0xff354f43,
    );
    for (int i = 0; i < 19; i++) {
      final x = 20 + rnd() * 210;
      tree(x, 350 + x * .18, 9 + rnd() * 37, 5 + rnd() * 7, 0xff465e4d);
    }
    shape(
      Path()
        ..moveTo(0, 394)
        ..quadraticBezierTo(112, 422, 310, 510)
        ..lineTo(0, 610),
      0xffb49b55,
    );
    shape(
      Path()
        ..moveTo(640, 405)
        ..quadraticBezierTo(417, 438, 110, 584)
        ..lineTo(640, 620),
      0xff6a7849,
    );
    for (final (x, y, h, w) in [
      (35.0, 443.0, 252.0, 50.0),
      (87.0, 465.0, 174.0, 32.0),
      (522.0, 456.0, 163.0, 32.0),
      (569.0, 454.0, 253.0, 47.0),
      (619.0, 465.0, 211.0, 39.0),
    ]) {
      tree(x, y, h, w, 0xff243f33);
    }
    for (int i = 0; i < 130; i++) {
      final x = rnd() * 640;
      final y = math.min(493 + x * .28, 550 - x * .12) + rnd() * 94;
      oval(
        x,
        y,
        30 + rnd() * 84,
        35 + rnd() * 57,
        [0xff53613c, 0xff344f36, 0xff233f32][i % 3],
      );
    }
    if (!panorama) {
      box(0, 566, 640, 240, 0, 0xffb86640);
      for (int i = 0; i < 90; i++) {
        final y = 567 + rnd() * 210;
        stroke(
          Path()
            ..moveTo(rnd() * 600 - 120, y)
            ..relativeLineTo(rnd() * 292, 0),
          0x35763e29,
        );
      }
      oval(290, 696, 492, 41, 0x6a612e21);
      void volume(
        double x,
        double y,
        double w,
        double h,
        int col,
        double angle,
      ) {
        c.save();
        c.translate(x, y);
        c.rotate(angle);
        box(0, 0, w, h, 7, col);
        box(22, 5, w - 26, h - 10, 3, 0xfff4dbab);
        for (int i = 0; i < 16; i++) {
          box(
            26 + rnd() * 34,
            6 + rnd() * (h - 12),
            w * .45 + rnd() * w * .25,
            1,
            1,
            0x69784f2a,
          );
        }
        box(1, 1, 33, h - 2, 7, col);
        box(10, 4, 3, h - 8, 1, 0xffc7a361);
        box(15, 4, 1, h - 8, 1, 0xffc7a361);
        c.restore();
      }

      volume(107, 642, 271, 53, 0xff213d30, .01);
      volume(126, 598, 270, 45, 0xff813e2e, .012);
      volume(100, 560, 253, 45, 0xffc8913e, -.035);
      shape(
        Path()
          ..moveTo(264, 629)
          ..lineTo(284, 629)
          ..lineTo(282, 682)
          ..lineTo(271, 673)
          ..lineTo(261, 683),
        0xffbb4e32,
      );
      oval(467, 682, 173, 29, 0xff764026);
      oval(471, 671, 177, 28, 0xffe6c793);
      stroke(
        Path()
          ..moveTo(522, 599)
          ..cubicTo(583, 566, 581, 645, 516, 645),
        0xfff6dfb1,
        14,
      );
      shape(
        Path()
          ..moveTo(404, 577)
          ..lineTo(530, 577)
          ..quadraticBezierTo(531, 666, 489, 672)
          ..lineTo(445, 672)
          ..quadraticBezierTo(408, 663, 404, 577),
        0xfff6e5bb,
      );
      oval(467, 577, 126, 25, 0xfff9e9c2);
      oval(467, 578, 111, 17, 0xff583524);
      for (int i = 0; i < 60; i++) {
        oval(441 + rnd() * 62, 597 + rnd() * 60, 2, 2, 0x728f673b);
      }
      for (int i = 0; i < 2; i++) {
        stroke(
          Path()
            ..moveTo(450 + 24.0 * i, 551)
            ..relativeCubicTo(28, -32, -30, -44, 1, -85),
          0xaffff0cf,
          4,
        );
      }
    }
    // Fine speckling breaks up large fields of flat colour.
    for (final color in [0x26fff5df, 0x18272014]) {
      c.drawPoints(
        PointMode.points,
        List.generate(
          panorama ? 14000 : 29000,
          (_) =>
              Offset(rnd() * 640, rnd() * size.height + (panorama ? 113 : 0)),
        ),
        fill(color)..strokeWidth = 1.35,
      );
    }
  }

  @override
  bool shouldRepaint(_Landscape old) =>
      old.panorama != panorama || old.wide != wide;
}

class _LakeMotion extends CustomPainter {
  _LakeMotion(this.panorama, this.wide, this.drift) : super(repaint: drift);
  final bool panorama, wide;
  final Animation<double> drift;

  @override
  void paint(Canvas c, Size size) {
    final phase = drift.value * 2 * math.pi;
    if (panorama) c.translate(0, -113);
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (int i = 0; i < 32; i++) {
      final wave = phase * (3 + i % 4) + i * 2.7;
      final x = 373 + 41 * math.sin(i * 1.76) + 10 * math.sin(wave);
      final y = 363.0 + i * 2.5;
      paint
        ..strokeWidth = 1 + i * .036
        ..color = const Color(
          0xffffebbc,
        ).withValues(alpha: .42 + .38 * math.cos(wave));
      c.drawLine(Offset(x, y), Offset(x + 8 + i % 6 * 4, y), paint);
    }
    void shape(Path path, int color) =>
        c.drawPath(path, paint..color = Color(color));
    for (final (x, y, w)
        in wide
            ? [(344.0, 394.0, .56), (444.0, 380.0, .32)]
            : [(323.0, 433.0, 1.0), (445.0, 404.0, .48)]) {
      c.save();
      final t = phase + (w < .5 ? 2 : 0);
      c.translate(x + 13 * math.sin(t), y + w * 1.6 * math.sin(6 * t));
      c.rotate(.035 * math.sin(6 * t + .5));
      c.scale(w);
      shape(
        Path()
          ..moveTo(-26, 0)
          ..lineTo(28, 0)
          ..lineTo(20, 7)
          ..lineTo(-18, 7),
        0xff68422a,
      );
      shape(
        Path()
          ..moveTo(0, -62)
          ..lineTo(0, -4)
          ..lineTo(-24, -4),
        0xfffff3d9,
      );
      shape(
        Path()
          ..moveTo(4, -46)
          ..lineTo(23, -5)
          ..lineTo(4, -4),
        0xffefd399,
      );
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_LakeMotion old) =>
      old.panorama != panorama || old.wide != wide || old.drift != drift;
}
