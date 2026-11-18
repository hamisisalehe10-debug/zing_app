import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'gate.dart';
import 'splash.dart';

/// true: baada ya skrini hii, onyesha splash ya Zing. false: nenda moja kwa moja kwenye app.
const bool kShowZingSplash = true;

/// false = mandhari nyeupe (hakuna ukurasa mweusi). true = mandhari nyeusi.
const bool kDark = false;

const Color _bg = kDark ? Colors.black : Colors.white;
const Color _hasw = kDark ? Colors.white : Color(0xFF101F35);
const Color _sub = kDark ? Colors.white70 : Color(0xFF6B7785);
const Color _foot = kDark ? Colors.white54 : Color(0xFF8A97A6);
const Color _blue = Color(0xFF0B5BD3);
const Color _gold = Color(0xFFD4A52A);

double _seg(double t, double a, double d, [Curve c = Curves.easeOut]) =>
    c.transform(((t - a) / d).clamp(0.0, 1.0).toDouble());

class GovSplash extends StatefulWidget {
  const GovSplash({super.key});
  @override
  State<GovSplash> createState() => _GovSplashState();
}

class _GovSplashState extends State<GovSplash>
    with SingleTickerProviderStateMixin {
  static const total = 3.8;
  late final AnimationController _c = AnimationController(
      vsync: this, duration: Duration(milliseconds: (total * 1000).round()));
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(_next);
  }

  void _next() {
    if (_gone || !mounted) return;
    _gone = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) =>
          kShowZingSplash ? const SplashScreen() : const Gate(),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _logo(double t) => Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
            width: 104, height: 118, child: CustomPaint(painter: _AtomPainter(t))),
        const SizedBox(width: 14),
        Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('HaSwa',
                  style: GoogleFonts.inter(
                      fontSize: 46,
                      fontWeight: FontWeight.w800,
                      color: _hasw,
                      height: 1.0)),
              Text('Digital',
                  style: GoogleFonts.inter(
                      fontSize: 46,
                      fontWeight: FontWeight.w800,
                      color: _gold,
                      height: 1.05)),
            ]),
      ]);

  Widget _card({required Widget child, bool circle = false}) => Container(
        padding: const EdgeInsets.all(8),
        decoration: kDark
            ? BoxDecoration(
                color: Colors.white,
                borderRadius: circle ? null : BorderRadius.circular(16),
                shape: circle ? BoxShape.circle : BoxShape.rectangle)
            : null,
        child: child,
      );

  Widget _emblems() => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _card(
            circle: true,
            child: Image.asset('assets/gov/tz_emblem.webp',
                height: 72,
                width: 72,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) => const SizedBox(width: 72, height: 72))),
        const SizedBox(width: 22),
        _card(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Image.asset('assets/gov/tie.png',
                    height: 60,
                    fit: BoxFit.contain,
                    errorBuilder: (c, e, s) =>
                        const SizedBox(width: 60, height: 60)))),
      ]);

  Widget _body(double t) {
    final logo = _seg(t, 0.15, 0.9, Curves.easeOutBack);
    final logoOp = _seg(t, 0.15, 0.6);
    final collab = _seg(t, 1.2, 0.6);
    final emb = _seg(t, 1.7, 0.7, Curves.easeOutBack);
    final embOp = _seg(t, 1.7, 0.5);
    final foot = _seg(t, 2.3, 0.6);
    final out = _seg(t, total - 0.4, 0.4, Curves.easeIn);
    return Opacity(
      opacity: 1 - out,
      child: Column(children: [
        const Spacer(flex: 3),
        Opacity(
            opacity: logoOp,
            child: Transform.scale(
                scale: 0.8 + 0.2 * logo,
                child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: FittedBox(fit: BoxFit.scaleDown, child: _logo(t))))),
        const Spacer(flex: 2),
        Opacity(
            opacity: collab,
            child: Text('In collaboration with',
                style: GoogleFonts.inter(
                    fontSize: 14,
                    color: _sub,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w500))),
        const SizedBox(height: 14),
        Opacity(
            opacity: embOp,
            child: Transform.translate(
                offset: Offset(0, 18 * (1 - emb.clamp(0.0, 1.0).toDouble())),
                child: _emblems())),
        const Spacer(flex: 3),
        Opacity(
            opacity: foot,
            child: Text(
                '\u00a9 ${DateTime.now().year} HaSwa Digital. All rights reserved.',
                style: GoogleFonts.inter(fontSize: 12, color: _foot))),
        const SizedBox(height: 18),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _bg,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _next,
          child: SafeArea(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => _body(_c.value * total),
            ),
          ),
        ),
      );
}

class _AtomPainter extends CustomPainter {
  final double t;
  _AtomPainter(this.t);
  @override
  void paint(Canvas c, Size size) {
    final s = size.width / 255;
    c.translate(size.width / 2, size.height / 2);
    c.scale(s);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..color = _blue
      ..isAntiAlias = true;
    void orbit(double rx, double ry, double deg) {
      c.save();
      c.rotate(deg * math.pi / 180);
      c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2),
          stroke);
      c.restore();
    }

    orbit(52, 142, 0);
    orbit(125, 38, 22);
    orbit(125, 38, -22);
    final gold = Paint()..color = _gold;
    c.drawCircle(Offset.zero, 30, gold);
    Offset on(double rx, double ry, double deg, double a) {
      final x = rx * math.cos(a);
      final y = ry * math.sin(a);
      final r = deg * math.pi / 180;
      return Offset(x * math.cos(r) - y * math.sin(r),
          x * math.sin(r) + y * math.cos(r));
    }

    c.drawCircle(on(125, 38, 22, math.pi + 0.2 + t * 1.1), 13, gold);
    c.drawCircle(on(125, 38, -22, 0.35 - t * 1.3), 13, gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
