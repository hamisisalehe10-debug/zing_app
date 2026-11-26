import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'gate.dart';

const Color _blue = Color(0xFF1259D6);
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
  static const total = 3.4;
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
      pageBuilder: (_, __, ___) => const Gate(),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _body(double t) {
    final ic = _seg(t, 0.1, 0.9, Curves.easeOutBack);
    final icOp = _seg(t, 0.1, 0.5);
    final t1 = _seg(t, 0.9, 0.6);
    final t2 = _seg(t, 1.25, 0.6);
    final ft = _seg(t, 1.9, 0.6);
    final out = _seg(t, total - 0.4, 0.4, Curves.easeIn);
    const w = 168.0;
    return Opacity(
      opacity: 1 - out,
      child: Stack(children: [
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Opacity(
              opacity: icOp,
              child: Transform.scale(
                scale: 0.55 + 0.45 * ic,
                child: Container(
                  width: w,
                  height: w,
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(w * 0.225),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x401259D6),
                            blurRadius: 36,
                            offset: Offset(0, 16))
                      ]),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(w * 0.225),
                    child: SvgPicture.asset('assets/brand/haswa_icon.svg',
                        width: w, height: w),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 26),
            Opacity(
              opacity: t1,
              child: Transform.translate(
                offset: Offset(0, 14 * (1 - t1)),
                child: Text('HaSwa Online',
                    style: GoogleFonts.poppins(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: _blue,
                        height: 1.1)),
              ),
            ),
            Opacity(
              opacity: t2,
              child: Transform.translate(
                offset: Offset(0, 14 * (1 - t2)),
                child: Text('School',
                    style: GoogleFonts.poppins(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        color: _gold,
                        height: 1.15)),
              ),
            ),
          ]),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 24,
          child: Opacity(
            opacity: ft,
            child: Text('\u00a9 ${DateTime.now().year} HaSwa Digital',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontSize: 12, color: const Color(0xFF8A97A6))),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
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
