import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Athari za msimu. Zinajiwasha na kujizima zenyewe kwa tarehe.
///  - Theluji: Des 1 hadi Jan 5 (isipokuwa siku za Mwaka Mpya)
///  - Taa za Krismasi: Des 20 hadi 26
///  - Fataki na confetti: Des 31 hadi Jan 2
enum SeasonLayer { snow, lights, fireworks, confetti }

class Seasonal {
  static bool enabled = true;
  static bool _greeted = false;

  static Set<SeasonLayer> layers([DateTime? t]) {
    final d = t ?? DateTime.now();
    final m = d.month;
    final day = d.day;
    final newYear = (m == 12 && day >= 31) || (m == 1 && day <= 2);
    if (newYear) return {SeasonLayer.fireworks, SeasonLayer.confetti};
    final s = <SeasonLayer>{};
    if (m == 12 || (m == 1 && day <= 5)) s.add(SeasonLayer.snow);
    if (m == 12 && day >= 20 && day <= 26) s.add(SeasonLayer.lights);
    return s;
  }

  /// [kichwa, maelezo] au null kama si siku ya salamu.
  static List<String>? greeting([DateTime? t]) {
    final l = layers(t);
    if (l.contains(SeasonLayer.fireworks)) {
      return [
        'Heri ya Mwaka Mpya',
        'Mwaka mpya, malengo mapya. Tuendelee kujifunza!'
      ];
    }
    if (l.contains(SeasonLayer.lights)) {
      return [
        'Heri ya Krismasi',
        'Tunakutakia sikukuu njema. Endelea kujifunza!'
      ];
    }
    return null;
  }
}

class SeasonalOverlay extends StatefulWidget {
  final Widget child;
  const SeasonalOverlay({super.key, required this.child});
  @override
  State<SeasonalOverlay> createState() => _SeasonalOverlayState();
}

class _SeasonalOverlayState extends State<SeasonalOverlay> {
  bool _showGreet = false;

  @override
  void initState() {
    super.initState();
    if (Seasonal.enabled && !Seasonal._greeted && Seasonal.greeting() != null) {
      Seasonal._greeted = true;
      _showGreet = true;
      Future.delayed(const Duration(seconds: 7), () {
        if (mounted) setState(() => _showGreet = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.maybeOf(context);
    final reduce = mq?.disableAnimations ?? false;
    final top = mq?.padding.top ?? 0.0;
    final layers =
        (Seasonal.enabled && !reduce) ? Seasonal.layers() : <SeasonLayer>{};
    final g = Seasonal.greeting();
    final gTop = top + (layers.contains(SeasonLayer.lights) ? 52.0 : 10.0);
    return Stack(
      textDirection: TextDirection.ltr,
      fit: StackFit.expand,
      children: [
        widget.child,
        if (layers.contains(SeasonLayer.snow))
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: _AnimPaint(
                    seconds: 60,
                    make: (t) => _SnowPainter(t, _makeFlakes(45))),
              ),
            ),
          ),
        if (layers.contains(SeasonLayer.confetti))
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: _AnimPaint(
                    seconds: 20,
                    make: (t) => _ConfettiPainter(t, _makePieces(36))),
              ),
            ),
          ),
        if (layers.contains(SeasonLayer.fireworks))
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: _AnimPaint(
                    seconds: 14,
                    make: (t) => _FireworksPainter(t, _makeBursts())),
              ),
            ),
          ),
        if (layers.contains(SeasonLayer.lights))
          Positioned(
            left: 0,
            right: 0,
            top: top,
            height: 46,
            child: IgnorePointer(
              child: RepaintBoundary(
                child: _AnimPaint(seconds: 3, make: (t) => _LightsPainter(t)),
              ),
            ),
          ),
        if (_showGreet && g != null)
          Positioned(
            left: 16,
            right: 16,
            top: gTop,
            child: _Greeting(
                title: g[0],
                sub: g[1],
                onClose: () => setState(() => _showGreet = false)),
          ),
      ],
    );
  }
}

class _Greeting extends StatelessWidget {
  final String title;
  final String sub;
  final VoidCallback onClose;
  const _Greeting(
      {required this.title, required this.sub, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final ac = Theme.of(context).colorScheme.primary;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        builder: (_, v, child) => Opacity(
          opacity: v,
          child:
              Transform.translate(offset: Offset(0, (1 - v) * -14), child: child),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: Container(
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE4E1D8)),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x1F141E32),
                      blurRadius: 14,
                      offset: Offset(0, 4))
                ],
              ),
              child: Row(children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: ac, shape: BoxShape.circle),
                  child: const Icon(Icons.celebration_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1B1F27))),
                      const SizedBox(height: 2),
                      Text(sub,
                          style: const TextStyle(
                              fontSize: 12.5, color: Color(0xFF5A6270))),
                    ],
                  ),
                ),
                const Icon(Icons.close_rounded,
                    size: 18, color: Color(0xFF5A6270)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimPaint extends StatefulWidget {
  final int seconds;
  final CustomPainter Function(Animation<double> t) make;
  const _AnimPaint({required this.seconds, required this.make});
  @override
  State<_AnimPaint> createState() => _AnimPaintState();
}

class _AnimPaintState extends State<_AnimPaint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final CustomPainter _p;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: Duration(seconds: widget.seconds))
      ..repeat();
    _p = widget.make(_c);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SizedBox.expand(child: CustomPaint(painter: _p));
}

// ---------------- Theluji ----------------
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

// ---------------- Taa za Krismasi ----------------
class _LightsPainter extends CustomPainter {
  final Animation<double> t;
  _LightsPainter(this.t) : super(repaint: t);

  static const List<Color> _cols = [
    Color(0xFFE53935),
    Color(0xFF43A047),
    Color(0xFFFFB300),
    Color(0xFF1E88E5),
  ];
  static final Paint _wire = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..color = const Color(0x99455A64);
  static final Paint _cap = Paint()..color = const Color(0xFF455A64);

  @override
  void paint(Canvas c, Size s) {
    const n = 12;
    const sag = 14.0;
    final path = Path()
      ..moveTo(0, 6)
      ..quadraticBezierTo(s.width / 2, 6 + 2 * sag, s.width, 6);
    c.drawPath(path, _wire);
    final p = t.value;
    for (var i = 0; i < n; i++) {
      final u = (i + 0.5) / n;
      final x = u * s.width;
      final y = 6 + 4 * sag * u * (1 - u);
      final a = 0.55 + 0.45 * (0.5 + 0.5 * math.sin(2 * math.pi * 2 * p + i * 0.9));
      final col = _cols[i % _cols.length];
      c.drawRect(
          Rect.fromCenter(center: Offset(x, y), width: 4, height: 4), _cap);
      c.drawCircle(Offset(x, y + 6), 9,
          Paint()..color = col.withAlpha((a * 70).round()));
      c.drawCircle(Offset(x, y + 6), 4.5,
          Paint()..color = col.withAlpha((a * 255).round()));
    }
  }

  @override
  bool shouldRepaint(covariant _LightsPainter old) => false;
}

// ---------------- Fataki ----------------
class _Burst {
  final double cx, cy, t0, maxR, rot;
  final Color c;
  const _Burst(this.cx, this.cy, this.t0, this.maxR, this.rot, this.c);
}

List<_Burst> _makeBursts() {
  final rnd = math.Random(11);
  const cols = [
    Color(0xFFFFC107),
    Color(0xFFFF5252),
    Color(0xFF40C4FF),
    Color(0xFF69F0AE),
    Color(0xFFE040FB),
    Color(0xFFFFFFFF),
  ];
  return List.generate(
      7,
      (i) => _Burst(
          0.12 + rnd.nextDouble() * 0.76,
          0.10 + rnd.nextDouble() * 0.32,
          i / 7.0 + rnd.nextDouble() * 0.05,
          70 + rnd.nextDouble() * 45,
          rnd.nextDouble() * math.pi,
          cols[i % cols.length]));
}

class _FireworksPainter extends CustomPainter {
  final Animation<double> t;
  final List<_Burst> bs;
  _FireworksPainter(this.t, this.bs) : super(repaint: t);

  @override
  void paint(Canvas c, Size s) {
    final p = t.value;
    final pt = Paint();
    for (final b in bs) {
      final q = (p - b.t0) % 1.0;
      if (q > 0.16) continue;
      final l = q / 0.16;
      final e = 1 - (1 - l) * (1 - l);
      pt.color = b.c.withAlpha(((1 - l) * 255).round());
      for (var i = 0; i < 20; i++) {
        final ang = b.rot + i * 2 * math.pi / 20;
        final x = b.cx * s.width + math.cos(ang) * b.maxR * e;
        final y = b.cy * s.height + math.sin(ang) * b.maxR * e + l * l * 28;
        c.drawCircle(Offset(x, y), 2.4 * (1 - 0.5 * l), pt);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FireworksPainter old) => false;
}

// ---------------- Confetti ----------------
class _Piece {
  final double x0, y0, cycles, sway, amp, rot, w, h, phase;
  final Color c;
  const _Piece(this.x0, this.y0, this.cycles, this.sway, this.amp, this.rot,
      this.w, this.h, this.phase, this.c);
}

List<_Piece> _makePieces(int n) {
  final rnd = math.Random(3);
  const cols = [
    Color(0xFFE53935),
    Color(0xFFFFB300),
    Color(0xFF43A047),
    Color(0xFF1E88E5),
    Color(0xFF8E24AA),
    Color(0xFFFF7043),
  ];
  return List.generate(
      n,
      (i) => _Piece(
          rnd.nextDouble(),
          rnd.nextDouble(),
          (2 + rnd.nextInt(3)).toDouble(),
          (2 + rnd.nextInt(4)).toDouble(),
          0.02 + rnd.nextDouble() * 0.03,
          (2 + rnd.nextInt(6)).toDouble(),
          5 + rnd.nextDouble() * 4,
          8 + rnd.nextDouble() * 6,
          rnd.nextDouble() * 2 * math.pi,
          cols[i % cols.length]));
}

class _ConfettiPainter extends CustomPainter {
  final Animation<double> t;
  final List<_Piece> ps;
  _ConfettiPainter(this.t, this.ps) : super(repaint: t);

  @override
  void paint(Canvas c, Size s) {
    final p = t.value;
    final pt = Paint();
    for (final f in ps) {
      final y = ((f.y0 + f.cycles * p) % 1.0) * (s.height + 30) - 15;
      final x =
          (f.x0 + math.sin(2 * math.pi * (f.sway * p) + f.phase) * f.amp) *
              s.width;
      pt.color = f.c;
      c.save();
      c.translate(x, y);
      c.rotate(2 * math.pi * f.rot * p + f.phase);
      c.drawRect(
          Rect.fromCenter(center: Offset.zero, width: f.w, height: f.h), pt);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => false;
}
