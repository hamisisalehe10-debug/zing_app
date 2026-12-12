import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Athari za msimu. Sasa: theluji kuanzia Desemba 1 hadi Januari 5.
enum SeasonEffect { none, snow }

class Seasonal {
  static bool enabled = true;
  static SeasonEffect now([DateTime? t]) {
    final d = t ?? DateTime.now();
    if (d.month == 12 || (d.month == 1 && d.day <= 5)) return SeasonEffect.snow;
    return SeasonEffect.none;
  }
}

class SeasonalOverlay extends StatelessWidget {
  final Widget child;
  const SeasonalOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final show =
        Seasonal.enabled && Seasonal.now() == SeasonEffect.snow && !reduce;
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        child,
        if (show)
          const Positioned.fill(
            child: IgnorePointer(child: RepaintBoundary(child: _Snow())),
          ),
      ],
    );
  }
}

class _Flake {
  final double x0, y0, r, amp, phase, cycles, sway;
  const _Flake(this.x0, this.y0, this.r, this.amp, this.phase, this.cycles,
      this.sway);
}

List<_Flake> _makeFlakes(int n) {
  final rnd = math.Random(7);
  return List.generate(n, (_) {
    final r = 1.6 + rnd.nextDouble() * 2.6;
    final cycles = (4 + ((r - 1.6) / 2.6) * 5).roundToDouble();
    return _Flake(
        rnd.nextDouble(),
        rnd.nextDouble(),
        r,
        0.01 + rnd.nextDouble() * 0.025,
        rnd.nextDouble() * 2 * math.pi,
        cycles,
        (3 + rnd.nextInt(4)).toDouble());
  });
}

class _Snow extends StatefulWidget {
  const _Snow();
  @override
  State<_Snow> createState() => _SnowState();
}

class _SnowState extends State<_Snow> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Flake> _f;

  @override
  void initState() {
    super.initState();
    _f = _makeFlakes(45);
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 60))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SizedBox.expand(child: CustomPaint(painter: _SnowPainter(_c, _f)));
}

class _SnowPainter extends CustomPainter {
  final Animation<double> t;
  final List<_Flake> flakes;
  _SnowPainter(this.t, this.flakes) : super(repaint: t);

  static final Paint _fill = Paint()..color = const Color(0xF2FFFFFF);
  static final Paint _edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9
    ..color = const Color(0xCC9CC4EA);

  @override
  void paint(Canvas c, Size s) {
    final p = t.value;
    for (final f in flakes) {
      final y = ((f.y0 + f.cycles * p) % 1.0) * (s.height + 20) - 10;
      final x =
          (f.x0 + math.sin(2 * math.pi * (f.sway * p) + f.phase) * f.amp) *
              s.width;
      c.drawCircle(Offset(x, y), f.r, _fill);
      c.drawCircle(Offset(x, y), f.r, _edge);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter old) => false;
}
