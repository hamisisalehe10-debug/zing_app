import 'dart:math' as math;
import 'package:flutter/material.dart';

enum SeasonEvent { none, christmas, ramadhan }

/// Matukio mawili tu: Ramadhani na Krismasi (Desemba).
class Seasonal {
  static bool enabled = true;

  /// Kujaribu tarehe nyingine (rudisha null kabla ya kutoa app).
  static DateTime? preview;

  /// Tarehe kamili za Ramadhani ikibadilika kwa kuona mwezi. Mfano:
  /// 2027: [DateTime(2027, 2, 8), DateTime(2027, 3, 9)],
  static final Map<int, List<DateTime>> ramadhanOverride = {};

  static SeasonEvent now([DateTime? t]) {
    final d = t ?? preview ?? DateTime.now();
    if (_isRamadhan(d)) return SeasonEvent.ramadhan;
    if (d.month == 12) return SeasonEvent.christmas;
    return SeasonEvent.none;
  }

  static bool _isRamadhan(DateTime d) {
    final o = ramadhanOverride[d.year];
    if (o != null && o.length == 2) {
      final day = DateTime(d.year, d.month, d.day);
      return !day.isBefore(o[0]) && !day.isAfter(o[1]);
    }
    return _hijriMonth(d) == 9;
  }

  // Kalenda ya Hijri (tabular). Inaweza kutofautiana na mwezi halisi kwa siku 1-2.
  static int _hijriMonth(DateTime d) {
    final a = (14 - d.month) ~/ 12;
    final y2 = d.year + 4800 - a;
    final m2 = d.month + 12 * a - 3;
    final jd = d.day +
        (153 * m2 + 2) ~/ 5 +
        365 * y2 +
        y2 ~/ 4 -
        y2 ~/ 100 +
        y2 ~/ 400 -
        32045;
    var l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l -
        ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
        (j ~/ 16) * ((15238 * j) ~/ 43) +
        29;
    return (24 * l) ~/ 709;
  }
}

/// Imebaki tu ili main.dart iendelee kuunganishwa; haionyeshi chochote tena.
class SeasonalOverlay extends StatelessWidget {
  final Widget child;
  const SeasonalOverlay({super.key, required this.child});
  @override
  Widget build(BuildContext context) => child;
}

/// Funika logo na hii: Desemba kofia ya Krismasi, Ramadhani mwezi na nyota.
class SeasonLogo extends StatelessWidget {
  final Widget child;
  const SeasonLogo({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final ev = Seasonal.enabled ? Seasonal.now() : SeasonEvent.none;
    if (ev == SeasonEvent.none) return child;
    final Widget deco = ev == SeasonEvent.christmas
        ? Align(
            alignment: Alignment.topRight,
            child: FractionalTranslation(
              translation: const Offset(0.08, -0.62),
              child: FractionallySizedBox(
                widthFactor: 0.7,
                child: Transform.rotate(
                  angle: 0.28,
                  child: AspectRatio(
                    aspectRatio: 100 / 96,
                    child: CustomPaint(painter: _HatPainter()),
                  ),
                ),
              ),
            ),
          )
        : Align(
            alignment: Alignment.topRight,
            child: FractionalTranslation(
              translation: const Offset(0.3, -0.35),
              child: FractionallySizedBox(
                widthFactor: 0.5,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: CustomPaint(painter: _CrescentPainter()),
                ),
              ),
            ),
          );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned.fill(child: IgnorePointer(child: deco)),
      ],
    );
  }
}

class _HatPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 100, s.height / 96);
    final body = Path()
      ..moveTo(6, 72)
      ..quadraticBezierTo(8, 14, 58, 6)
      ..quadraticBezierTo(80, 4, 88, 32)
      ..quadraticBezierTo(70, 30, 94, 72)
      ..close();
    c.drawPath(
        body,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEF5350), Color(0xFFB71C1C)],
          ).createShader(const Rect.fromLTWH(0, 0, 100, 96)));
    final band = RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 62, 100, 26), const Radius.circular(13));
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0x33000000);
    c.drawRRect(band, Paint()..color = Colors.white);
    c.drawRRect(band, edge);
    c.drawCircle(const Offset(88, 32), 11, Paint()..color = Colors.white);
    c.drawCircle(const Offset(88, 32), 11, edge);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _CrescentPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final outer = Path()
      ..addOval(Rect.fromCircle(center: Offset(w * 0.46, h * 0.5), radius: w * 0.40));
    final inner = Path()
      ..addOval(Rect.fromCircle(center: Offset(w * 0.60, h * 0.46), radius: w * 0.33));
    final moon = Path.combine(PathOperation.difference, outer, inner);
    final gold = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFE082), Color(0xFFF9A825)],
      ).createShader(Offset.zero & s);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x66B26A00);
    c.drawPath(moon, gold);
    c.drawPath(moon, edge);
    final star = Path();
    final cx = w * 0.78, cy = h * 0.40, big = w * 0.15, small = big * 0.42;
    for (var i = 0; i < 10; i++) {
      final ang = -math.pi / 2 + i * math.pi / 5;
      final rad = i.isEven ? big : small;
      final x = cx + math.cos(ang) * rad;
      final y = cy + math.sin(ang) * rad;
      if (i == 0) {
        star.moveTo(x, y);
      } else {
        star.lineTo(x, y);
      }
    }
    star.close();
    c.drawPath(star, gold);
    c.drawPath(star, edge);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
