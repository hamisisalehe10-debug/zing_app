import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
// import 'package:audioplayers/audioplayers.dart';
import 'package:lottie/lottie.dart';
import 'gate.dart';

class _Kf {
  final double p, dy, sx, sy;
  const _Kf(this.p, this.dy, this.sx, this.sy);
}

_Kf _sample(List<_Kf> f, double raw) {
  final p = raw.clamp(0.0, 1.0).toDouble();
  for (var i = 0; i < f.length - 1; i++) {
    final a = f[i], b = f[i + 1];
    if (p <= b.p) {
      final k = Curves.ease
          .transform(((p - a.p) / (b.p - a.p)).clamp(0.0, 1.0).toDouble());
      return _Kf(p, a.dy + (b.dy - a.dy) * k, a.sx + (b.sx - a.sx) * k,
          a.sy + (b.sy - a.sy) * k);
    }
  }
  return f.last;
}

const _stretch = <_Kf>[
  _Kf(0, 0, 1, 1),
  _Kf(.3, 0, 1.25, .7),
  _Kf(.6, 0, .8, 1.5),
  _Kf(.8, 0, 1.1, .9),
  _Kf(1, 0, 1, 1),
];

double _wig(double t) {
  final p = ((t - 3.1) / .8).clamp(0.0, 1.0).toDouble();
  double l(double a, double b, double x) =>
      a + (b - a) * Curves.ease.transform(x.clamp(0.0, 1.0).toDouble());
  if (p < .25) return l(0, -3, p / .25);
  if (p < .75) return l(-3, 3, (p - .25) / .5);
  return l(3, 0, (p - .75) / .25);
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _total = 4.2;
  static const _cues = <String, double>{
    'z': .59, 'i': .89, 'n': 1.19, 'g1': 1.49, 'g2': 2.2,
  };
  // removed sound: final _snd = <String, AudioPlayer>{};
  final _fired = <String>{};

  void _cue() {
    final t = _c.value * _total;
    _cues.forEach((k, at) {
      if (t >= at && _fired.add(k)) {
        _snd[k]?.resume().catchError((_) {});
      }
    });
  }
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4200));

  @override
  void initState() {
    super.initState();
    for (final k in _cues.keys) {
      // removed sound: final p = AudioPlayer();
      _snd[k] = p;
      p.setSource(AssetSource('sounds/snd_$k.wav')).catchError((_) {});
    }
    _c.addListener(_cue);
    _c.forward().whenComplete(() async {
      await Future.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => const Gate(),
        transitionDuration: const Duration(milliseconds: 400),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ));
    });
  }

  @override
  void dispose() {
    _c.removeListener(_cue);
    for (final p in _snd.values) {
      p.dispose();
    }
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final fs = math.min(size.width * 0.28, 130.0);
    final bs = math.min(size.width * 0.36, 150.0);
    final drop = <_Kf>[
      _Kf(0, -size.height * .75, .8, 1.4),
      const _Kf(.42, 0, .85, 1.35),
      const _Kf(.52, 0, 1.4, .55),
      const _Kf(.68, -45, .9, 1.25),
      const _Kf(.84, 0, 1.15, .8),
      const _Kf(1, 0, 1, 1),
    ];

    Widget letter(String ch, Color color, double t, double delay,
        {bool g = false}) {
      var k = _sample(drop, (t - delay) / 1.0);
      if (g && t >= 2.2) k = _sample(_stretch, (t - 2.2) / .9);
      Widget child = Text(ch,
          style: GoogleFonts.nunito(
              fontSize: fs,
              fontWeight: FontWeight.w900,
              height: 1,
              letterSpacing: -2,
              color: color));
      if (g) {
        final popP = ((t - 2.5) / .7).clamp(0.0, 1.0).toDouble();
        final pop = math.max(const Cubic(.2, 1.8, .4, 1).transform(popP), 0.0001);
        child = Stack(clipBehavior: Clip.none, children: [
          child,
          Positioned(
            left: -200,
            right: -200,
            bottom: fs * .92,
            child: Center(
              child: Transform.rotate(
                angle: (-20 + 20 * pop) * math.pi / 180,
                alignment: Alignment.bottomCenter,
                child: Transform.scale(
                  scale: pop,
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    width: bs,
                    height: bs,
                    child: Lottie.asset('assets/birdie.json',
                        repeat: true,
                        errorBuilder: (c, e, s) => const SizedBox()),
                  ),
                ),
              ),
            ),
          ),
        ]);
      }
      return Transform.translate(
        offset: Offset(0, k.dy),
        child: Transform.scale(
            scaleX: k.sx,
            scaleY: k.sy,
            alignment: Alignment.bottomCenter,
            child: child),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value * _total;
            final tag = Curves.ease
                .transform(((t - 3.3) / .8).clamp(0.0, 1.0).toDouble());
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: _wig(t) * math.pi / 180,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      letter('z', const Color(0xFF08C49A), t, .2),
                      letter('i', const Color(0xFFFFB400), t, .5),
                      letter('n', const Color(0xFFFF6B3D), t, .8),
                      letter('g', const Color(0xFF3D9BFF), t, 1.1, g: true),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Opacity(
                  opacity: tag,
                  child: Text('Jifunze kwa furaha!',
                      style: GoogleFonts.nunito(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF8A97A6))),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
