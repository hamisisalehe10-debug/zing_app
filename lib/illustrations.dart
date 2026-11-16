import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'widgets.dart';

double _tri(double p) => p < .5 ? p * 2 : (1 - p) * 2;
double _ease(double x) =>
    Curves.easeInOut.transform(x.clamp(0.0, 1.0).toDouble());

Widget _frame(double ratio, CustomPainter Function(double) make) =>
    ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: AspectRatio(
        aspectRatio: ratio,
        child: Clock(builder: (c, t) => CustomPaint(painter: make(t))),
      ),
    );

class FlameDots extends StatelessWidget {
  const FlameDots({super.key});
  @override
  Widget build(BuildContext context) =>
      _frame(300 / 80, (t) => _FlamePainter(t));
}

class PathIll extends StatelessWidget {
  const PathIll({super.key});
  @override
  Widget build(BuildContext context) =>
      _frame(300 / 250, (t) => _PathPainter(t));
}

class QuizIll extends StatelessWidget {
  const QuizIll({super.key});
  @override
  Widget build(BuildContext context) =>
      _frame(300 / 210, (t) => _QuizPainter(t));
}

class _FlamePainter extends CustomPainter {
  final double t;
  _FlamePainter(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300);
    final k = _ease(_tri((t % 2.2) / 2.2));
    final flame = Path()
      ..moveTo(0, -26)
      ..cubicTo(4, -15, 15, -10, 15, 5)
      ..cubicTo(15, 15, 8, 21, 0, 21)
      ..cubicTo(-8, 21, -15, 15, -15, 5)
      ..cubicTo(-15, -1, -11, -6, -8, -9)
      ..cubicTo(-8, -3, -6, 0, -4, 0)
      ..cubicTo(-5, -9, -3, -18, 0, -26)
      ..close();
    canvas.save();
    canvas.translate(150, 34);
    canvas.translate(0, 21);
    canvas.rotate((-2 + 4 * k) * math.pi / 180);
    canvas.scale(1 + .06 * k, 1 + .12 * k);
    canvas.translate(0, -21);
    canvas.drawPath(flame, Paint()..color = const Color(0xFFFFA928));
    canvas.restore();
    const grey = Color(0xFFE5E5E5);
    for (var i = 0; i < 7; i++) {
      final p = ((t - i * .5) % 6) / 6;
      Color c;
      if (p < .08) {
        c = grey;
      } else if (p < .16) {
        c = Color.lerp(grey, kEm, (p - .08) / .08)!;
      } else if (p < .88) {
        c = kEm;
      } else {
        c = Color.lerp(kEm, grey, (p - .88) / .12)!;
      }
      canvas.drawCircle(Offset(30 + i * 40.0, 66), 9, Paint()..color = c);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _PathPainter extends CustomPainter {
  final double t;
  _PathPainter(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300);
    final road = Path()
      ..moveTo(150, 40)
      ..quadraticBezierTo(85, 70, 105, 105)
      ..quadraticBezierTo(125, 135, 150, 165)
      ..quadraticBezierTo(180, 195, 195, 215);
    canvas.drawPath(
        road,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 12
          ..strokeCap = StrokeCap.round
          ..color = kLine);
    final chk = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final check = Path()
      ..moveTo(-11, 0)
      ..lineTo(-3, 8)
      ..lineTo(12, -8);
    final star = Path()
      ..moveTo(0, -12)
      ..lineTo(3.5, -3.5)
      ..lineTo(12.5, -3)
      ..lineTo(5.5, 2.8)
      ..lineTo(7.8, 11.5)
      ..lineTo(0, 6.8)
      ..lineTo(-7.8, 11.5)
      ..lineTo(-5.5, 2.8)
      ..lineTo(-12.5, -3)
      ..lineTo(-3.5, -3.5)
      ..close();
    void node(int i, double cx, double cy, double r, Color col,
        void Function() inner) {
      final tt = t - i * .4;
      var sc = 1.0;
      if (tt > 0) sc = 1 + .14 * _ease(_tri((tt % 2.4) / 2.4));
      canvas.save();
      canvas.translate(cx, cy);
      canvas.scale(sc);
      canvas.drawCircle(Offset.zero, r, Paint()..color = col);
      inner();
      canvas.restore();
    }

    node(0, 150, 40, 26, kEm, () => canvas.drawPath(check, chk));
    node(1, 105, 105, 26, kEm, () => canvas.drawPath(check, chk));
    node(2, 150, 165, 26, const Color(0xFFFFD45C),
        () => canvas.drawCircle(Offset.zero, 8, Paint()..color = Colors.white));
    node(3, 195, 222, 22, const Color(0xFFD9D9D9),
        () => canvas.drawPath(star, Paint()..color = Colors.white));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _QuizPainter extends CustomPainter {
  final double t;
  _QuizPainter(this.t);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 300);
    void box(double x, double y, double w, double h, double r, Color fill,
        Color stroke) {
      final rr = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h), Radius.circular(r));
      canvas.drawRRect(rr, Paint()..color = fill);
      canvas.drawRRect(
          rr,
          Paint()
            ..color = stroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
    }

    void bar(double x, double y, double w, Color c) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(x, y, w, 12), const Radius.circular(6)),
          Paint()..color = c);
    }

    box(10, 8, 280, 194, 22, Colors.white, kLine);
    bar(34, 28, 150, const Color(0xFFD9D9D9));
    bar(34, 48, 100, kLine);
    box(30, 76, 240, 38, 13, Colors.white, kLine);
    final p = (t % 5) / 5;
    const okFill = Color(0xFFD9F7EE);
    Color fill, stroke;
    if (p < .30) {
      fill = Colors.white;
      stroke = kLine;
    } else if (p < .38) {
      final f = (p - .30) / .08;
      fill = Color.lerp(Colors.white, okFill, f)!;
      stroke = Color.lerp(kLine, kEm, f)!;
    } else if (p < .90) {
      fill = okFill;
      stroke = kEm;
    } else {
      final f = (p - .90) / .10;
      fill = Color.lerp(okFill, Colors.white, f)!;
      stroke = Color.lerp(kEm, kLine, f)!;
    }
    box(30, 122, 240, 38, 13, fill, stroke);
    box(30, 168, 240, 26, 13, Colors.white, kLine);
    double f;
    if (p < .36) {
      f = 0;
    } else if (p < .48) {
      f = (p - .36) / .12;
    } else if (p < .90) {
      f = 1;
    } else {
      f = 1 - (p - .90) / .10;
    }
    if (f > 0) {
      final cp = Path()
        ..moveTo(46, 141)
        ..lineTo(55, 150)
        ..lineTo(72, 131);
      final m = cp.computeMetrics().first;
      canvas.drawPath(
          m.extractPath(0, m.length * f),
          Paint()
            ..color = kEm
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
    }
    final sp = <List<dynamic>>[
      [236.0, 128.0, 4.0, const Color(0xFFFFD45C)],
      [252.0, 140.0, 3.0, kEm],
      [240.0, 156.0, 3.5, const Color(0xFFFFA928)],
    ];
    for (var i = 0; i < 3; i++) {
      final pp = (((t - i * .08) % 5) + 5) % 5 / 5;
      double op, sc, ty;
      if (pp < .38) {
        op = 0;
        sc = .2;
        ty = 0;
      } else if (pp < .46) {
        final g = (pp - .38) / .08;
        op = g;
        sc = .2 + 1.0 * g;
        ty = -6 * g;
      } else if (pp < .60) {
        final g = (pp - .46) / .14;
        op = 1 - g;
        sc = 1.2 - .6 * g;
        ty = -6 - 8 * g;
      } else {
        op = 0;
        sc = .6;
        ty = -14;
      }
      if (op > .01) {
        final col = (sp[i][3] as Color).withAlpha((op * 255).round());
        canvas.drawCircle(Offset(sp[i][0] as double, (sp[i][1] as double) + ty),
            (sp[i][2] as double) * sc, Paint()..color = col);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
