import 'congrats_owl.dart';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'svganim.dart';

class UnitInfo {
  final String title, next, form, c1, c2;
  final int unit, lessons, stars, max;
  const UnitInfo(
      {required this.title,
      required this.next,
      required this.form,
      required this.unit,
      required this.lessons,
      required this.stars,
      required this.max,
      required this.c1,
      required this.c2});
  factory UnitInfo.fromJson(Map<String, dynamic> d) {
    int n(dynamic v) => v is num ? v.toInt() : 0;
    return UnitInfo(
        title: (d['title'] ?? '').toString(),
        next: (d['next'] ?? '').toString(),
        form: (d['form'] ?? '').toString(),
        unit: n(d['unit']),
        lessons: n(d['lessons']),
        stars: n(d['stars']),
        max: n(d['max']),
        c1: (d['c1'] ?? '#08c49a').toString(),
        c2: (d['c2'] ?? '#059b78').toString());
  }
}

/// Call after a lesson is completed. Shows the celebration only when the
/// whole unit has just been finished (once per unit).
Future<void> maybeCelebrateUnit(BuildContext context, String lessonId,
    {String win = ''}) async {
  final d = await Api.get(
      '/api/app.php?a=unit&l=${Uri.encodeComponent(lessonId)}');
  if (d['celebrate'] != true) return;
  if (!context.mounted) return;
  await showUnitComplete(context, UnitInfo.fromJson(d), win: win);
}

Future<void> showUnitComplete(BuildContext context, UnitInfo info,
        {String win = ''}) =>
    Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => UnitCompleteScreen(info: info, win: win),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));

Future<void> previewUnitComplete(BuildContext context) => showUnitComplete(
    context,
    const UnitInfo(
        title: 'Cells and living things',
        next: 'Classification',
        form: 'Form One',
        unit: 1,
        lessons: 5,
        stars: 13,
        max: 15,
        c1: '#08c49a',
        c2: '#059b78'));

Color _hex(String h) {
  var s = h.replaceAll('#', '');
  if (s.length == 3) s = s.split('').map((x) => '$x$x').join();
  return Color(int.tryParse('ff$s', radix: 16) ?? 0xFF08C49A);
}

double _p(double t, double start, double dur, [Curve c = Curves.easeOut]) =>
    c.transform(((t - start) / dur).clamp(0.0, 1.0).toDouble());

String _withClass(String svg, String cls) {
  final m = RegExp(r'<svg\b[^>]*>').firstMatch(svg);
  if (m == null) return svg;
  final tag = m.group(0)!;
  final cm = RegExp(r'class\s*=\s*"([^"]*)"').firstMatch(tag);
  final nt = cm != null
      ? tag.replaceFirst(cm.group(0)!, 'class="${cm.group(1)} $cls"')
      : tag.replaceFirst('<svg', '<svg class="$cls"');
  return svg.replaceFirst(tag, nt);
}

Path _spark(double cx, double cy, double s) => Path()
  ..moveTo(cx, cy - s)
  ..quadraticBezierTo(cx, cy, cx + s, cy)
  ..quadraticBezierTo(cx, cy, cx, cy + s)
  ..quadraticBezierTo(cx, cy, cx - s, cy)
  ..quadraticBezierTo(cx, cy, cx, cy - s)
  ..close();

class _Fanfare {
  static Uint8List? _b;
  static final AudioPlayer _pl = AudioPlayer();

  static Uint8List _build() {
    const sr = 22050;
    const total = 5.0;
    final n = (total * sr).ceil();
    final buf = List<double>.filled(n, 0.0);
    final rnd = math.Random(7);

    void tone(double f, double d, double st, double amp) {
      final s0 = (st * sr).floor();
      final cnt = (d * sr).floor();
      for (var k = 0; k < cnt && s0 + k < n; k++) {
        final tt = k / sr;
        final attack = k < 200 ? k / 200 : 1.0;
        final env = attack * math.pow(0.02, tt / d);
        final w = math.sin(2 * math.pi * f * tt) +
            0.3 * math.sin(4 * math.pi * f * tt);
        buf[s0 + k] += w * env * amp;
      }
    }

    var lp = 0.0;
    final w0 = (0.15 * sr).floor();
    final wn = (0.6 * sr).floor();
    for (var k = 0; k < wn && w0 + k < n; k++) {
      lp = lp * 0.82 + (rnd.nextDouble() * 2 - 1) * 0.18;
      buf[w0 + k] += lp * math.sin(math.pi * k / wn) * 0.9;
    }

    tone(523.25, 0.22, 0.0, 0.16);
    tone(659.25, 0.22, 0.14, 0.16);
    tone(783.99, 0.22, 0.28, 0.16);
    tone(1046.5, 0.5, 0.42, 0.16);
    for (final f in [523.25, 659.25, 783.99, 1046.5]) {
      tone(f, 1.3, 0.95, 0.13);
    }
    tone(1568.0, 0.35, 1.5, 0.12);
    tone(2093.0, 0.35, 1.75, 0.12);
    tone(1568.0, 0.6, 2.0, 0.12);
    tone(880.0, 0.6, 2.3, 0.14);
    tone(1108.7, 0.6, 2.55, 0.14);
    tone(1318.5, 0.9, 2.8, 0.16);

    for (var c = 0; c < 170; c++) {
      final st = 0.9 + rnd.nextDouble() * 3.6;
      final s0 = (st * sr).floor();
      final cnt = (0.035 * sr).floor();
      final gain = 0.28 * (1 - (st - 0.9) / 4.6);
      for (var k = 0; k < cnt && s0 + k < n; k++) {
        buf[s0 + k] +=
            (rnd.nextDouble() * 2 - 1) * math.pow(0.03, k / cnt) * gain;
      }
    }

    var peak = 0.0;
    for (final v in buf) {
      if (v.abs() > peak) peak = v.abs();
    }
    final scale = peak > 0.95 ? 0.95 / peak : 1.0;

    final data = ByteData(44 + n * 2);
    void str(int o, String s) {
      for (var i = 0; i < s.length; i++) {
        data.setUint8(o + i, s.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    data.setUint32(4, 36 + n * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, sr, Endian.little);
    data.setUint32(28, sr * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    str(36, 'data');
    data.setUint32(40, n * 2, Endian.little);
    for (var k = 0; k < n; k++) {
      final v = (buf[k] * scale * 32767).clamp(-32767.0, 32767.0).toInt();
      data.setInt16(44 + k * 2, v, Endian.little);
    }
    return data.buffer.asUint8List();
  }

  static Future<void> play() async {
    try {
      _b ??= _build();
      await _pl.play(BytesSource(_b!));
    } catch (_) {}
  }
}

class _P {
  final double x, delay, speed, amp, freq, phase, size, rot0, rotSp, flip;
  final Color color;
  final int shape;
  _P(this.x, this.delay, this.speed, this.amp, this.freq, this.phase,
      this.size, this.rot0, this.rotSp, this.flip, this.color, this.shape);
}

List<_P> _makeConfetti() {
  final r = math.Random(11);
  const cols = [
    Color(0xFFFFC800),
    Color(0xFFFF6B3D),
    Color(0xFF3D9BFF),
    Color(0xFFFFFFFF),
    Color(0xFFA560E8),
    Color(0xFF08C49A),
    Color(0xFFFF4B8B),
  ];
  return List.generate(
      130,
      (i) => _P(
          r.nextDouble(),
          r.nextDouble() * 2.5,
          .22 + r.nextDouble() * .25,
          12 + r.nextDouble() * 26,
          1 + r.nextDouble() * 2,
          r.nextDouble() * 6.28,
          7 + r.nextDouble() * 9,
          r.nextDouble() * 6.28,
          (r.nextDouble() - .5) * 8,
          2 + r.nextDouble() * 3,
          cols[r.nextInt(cols.length)],
          r.nextInt(3)));
}

class _ConfettiPainter extends CustomPainter {
  final double t;
  final List<_P> ps;
  _ConfettiPainter(this.t, this.ps);
  @override
  void paint(Canvas c, Size s) {
    final paint = Paint();
    for (final p in ps) {
      final tt = t - .35 - p.delay;
      if (tt < 0) continue;
      final u = (tt * p.speed) % 1.25;
      final y = (u - .1) * s.height;
      final x = p.x * s.width + math.sin(tt * p.freq + p.phase) * p.amp;
      c.save();
      c.translate(x, y);
      c.rotate(p.rot0 + tt * p.rotSp);
      c.scale(1.0, math.cos(tt * p.flip + p.phase));
      paint.color = p.color;
      if (p.shape == 0) {
        c.drawRect(
            Rect.fromCenter(
                center: Offset.zero, width: p.size, height: p.size * .55),
            paint);
      } else if (p.shape == 1) {
        c.drawCircle(Offset.zero, p.size * .3, paint);
      } else {
        c.drawPath(
            Path()
              ..moveTo(0, -p.size * .5)
              ..lineTo(p.size * .45, p.size * .4)
              ..lineTo(-p.size * .45, p.size * .4)
              ..close(),
            paint);
      }
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _FwPainter extends CustomPainter {
  final double t;
  _FwPainter(this.t);
  static const cols = [
    Color(0xFFFFD84D),
    Color(0xFFFF6B3D),
    Color(0xFF3D9BFF),
    Color(0xFFFFFFFF),
    Color(0xFFFF4B8B),
    Color(0xFF9CFFD9),
  ];
  @override
  void paint(Canvas c, Size s) {
    const period = .9, life = 1.7, t0 = .9;
    final kMax = ((t - t0) / period).floor();
    final kMin = ((t - t0 - life) / period).ceil();
    for (var k = math.max(0, kMin); k <= kMax; k++) {
      final age = t - t0 - k * period;
      if (age < 0 || age > life) continue;
      final r = math.Random(k * 977 + 13);
      final ox = s.width * (.15 + r.nextDouble() * .7);
      final oy = s.height * (.12 + r.nextDouble() * .38);
      final col = cols[k % cols.length];
      final col2 = cols[(k + 3) % cols.length];
      final fade = (1 - age / life).clamp(0.0, 1.0).toDouble();
      for (var i = 0; i < 36; i++) {
        final a = (i / 36) * 2 * math.pi + r.nextDouble() * .2;
        final sp = 90 + r.nextDouble() * 110;
        double pos(double ag) => sp * ag * (1 - ag / 3.4);
        final a2 = math.max(0.0, age - .07);
        final px = ox + math.cos(a) * pos(age);
        final py = oy + math.sin(a) * pos(age) + 70 * age * age;
        final qx = ox + math.cos(a) * pos(a2);
        final qy = oy + math.sin(a) * pos(a2) + 70 * a2 * a2;
        final paint = Paint()
          ..color = (i.isEven ? col : col2).withAlpha((fade * 255).round())
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 3.2 * fade + 1;
        c.drawLine(Offset(qx, qy), Offset(px, py), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _RaysPainter extends CustomPainter {
  final double t;
  _RaysPainter(this.t);
  @override
  void paint(Canvas c, Size s) {
    final a = (34 * math.min(1.0, t / .8)).round();
    final paint = Paint()..color = Colors.white.withAlpha(a);
    final big = s.height;
    c.save();
    c.translate(s.width / 2, s.height * .26);
    c.rotate(t * .12);
    for (var i = 0; i < 12; i++) {
      final a0 = i * 2 * math.pi / 12;
      final a1 = a0 + math.pi / 12;
      c.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(math.cos(a0) * big, math.sin(a0) * big)
            ..lineTo(math.cos(a1) * big, math.sin(a1) * big)
            ..close(),
          paint);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class _TrophyPainter extends CustomPainter {
  final double t;
  _TrophyPainter(this.t);
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 200, size.height / 220);
    final glowA = .35 + .15 * math.sin(t * 2.5);
    c.drawCircle(
        const Offset(100, 100),
        130,
        Paint()
          ..shader = ui.Gradient.radial(const Offset(100, 100), 130, [
            Color.fromRGBO(255, 226, 122, glowA),
            const Color.fromRGBO(255, 226, 122, 0)
          ]));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(58, 192, 84, 18), const Radius.circular(6)),
        Paint()..color = const Color(0xFFB97F00));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(72, 176, 56, 20), const Radius.circular(5)),
        Paint()..color = const Color(0xFFE0A100));
    c.drawRect(
        Rect.fromLTWH(88, 148, 24, 32),
        Paint()
          ..shader = ui.Gradient.linear(
              const Offset(88, 0),
              const Offset(112, 0),
              const [Color(0xFFE0A100), Color(0xFFFFE27A), Color(0xFFE0A100)],
              const [0.0, 0.5, 1.0]));
    final hp = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFE0A100);
    c.drawPath(
        Path()
          ..moveTo(48, 56)
          ..cubicTo(8, 52, 10, 112, 58, 114),
        hp);
    c.drawPath(
        Path()
          ..moveTo(152, 56)
          ..cubicTo(192, 52, 190, 112, 142, 114),
        hp);
    final cup = Path()
      ..moveTo(45, 40)
      ..lineTo(155, 40)
      ..cubicTo(155, 100, 135, 135, 100, 152)
      ..cubicTo(65, 135, 45, 100, 45, 40)
      ..close();
    c.drawPath(
        cup,
        Paint()
          ..shader = ui.Gradient.linear(
              const Offset(45, 40),
              const Offset(155, 150),
              const [Color(0xFFFFE27A), Color(0xFFFFC800), Color(0xFFE09B00)],
              const [0.0, 0.5, 1.0]));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(38, 32, 124, 16), const Radius.circular(8)),
        Paint()..color = const Color(0xFFFFD84D));
    final star = Path();
    for (var k = 0; k < 10; k++) {
      final r = k.isEven ? 26.0 : 11.0;
      final a = -math.pi / 2 + k * math.pi / 5;
      final x = 100 + math.cos(a) * r;
      final y = 86 + math.sin(a) * r;
      if (k == 0) {
        star.moveTo(x, y);
      } else {
        star.lineTo(x, y);
      }
    }
    star.close();
    c.drawPath(star.shift(const Offset(0, 3)),
        Paint()..color = const Color(0x33B97F00));
    c.drawPath(star, Paint()..color = const Color(0xFFFFF8D6));
    final sp = (t % 3.4) / 1.1;
    if (sp < 1) {
      c.save();
      c.clipPath(cup);
      final x = -50 + 260 * sp;
      c.drawPath(
          Path()
            ..moveTo(x, 30)
            ..lineTo(x + 26, 30)
            ..lineTo(x - 14, 160)
            ..lineTo(x - 40, 160)
            ..close(),
          Paint()..color = const Color(0x66FFFFFF));
      c.restore();
    }
    const pts = [
      Offset(20, 40),
      Offset(182, 30),
      Offset(28, 172),
      Offset(176, 150),
      Offset(100, 6)
    ];
    for (var k = 0; k < pts.length; k++) {
      final s = math.max(0.0, math.sin(t * 3 + k * 1.3));
      if (s > .02) {
        c.drawPath(_spark(pts[k].dx, pts[k].dy, 4 + 10 * s),
            Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}

class UnitCompleteScreen extends StatefulWidget {
  final UnitInfo info;
  final String win;
  const UnitCompleteScreen({super.key, required this.info, this.win = ''});
  @override
  State<UnitCompleteScreen> createState() => _UnitState();
}

class _UnitState extends State<UnitCompleteScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 3600))
    ..forward();
  final List<_P> _conf = _makeConfetti();

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    Future.delayed(const Duration(milliseconds: 1250), HapticFeedback.mediumImpact);
    Future.delayed(const Duration(milliseconds: 2400), HapticFeedback.lightImpact);
    _Fanfare.play();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  TextStyle _t(double size, {Color c = Colors.white, double ls = 0}) =>
      GoogleFonts.poppins(
          fontSize: size,
          fontWeight: FontWeight.w900,
          color: c,
          letterSpacing: ls);

  Widget _trophy(double t, double size) {
    final s = _p(t, .25, 1.1, Curves.elasticOut);
    final bob = t > 1.4 ? math.sin((t - 1.4) * 2.2) * 5 : 0.0;
    return Transform.translate(
      offset: Offset(0, bob),
      child: Transform.scale(
        scale: s,
        child: SizedBox(
            width: size,
            height: size * 1.2,
            child: OwlCelebration(size: size)),
      ),
    );
  }

  Widget _title(double t) {
    const txt = 'Unit complete!';
    final letters = <Widget>[];
    for (var i = 0; i < txt.length; i++) {
      final p = ((t - 1.2 - i * .05) / .7).clamp(0.0, 1.0).toDouble();
      final b = Curves.bounceOut.transform(p);
      letters.add(Opacity(
        opacity: math.min(1.0, p * 5),
        child: Transform.translate(
          offset: Offset(0, -(1 - b) * 140),
          child: Text(txt[i] == ' ' ? '\u00a0' : txt[i],
              style: GoogleFonts.poppins(
                  fontSize: 36,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  shadows: const [
                    Shadow(color: Color(0x33000000), offset: Offset(0, 3))
                  ])),
        ),
      ));
    }
    return Row(mainAxisSize: MainAxisSize.min, children: letters);
  }

  Widget _unitLine(double t, UnitInfo i) {
    final p = _p(t, 1.9, .5);
    return Opacity(
      opacity: p,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - p)),
        child: Column(children: [
          Text('${i.form.toUpperCase()} \u00b7 UNIT ${i.unit}',
              style: _t(12, c: Colors.white70, ls: 1.2)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(i.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _t(22)),
          ),
        ]),
      ),
    );
  }

  Widget _stars(double t, UnitInfo i) {
    final fill = i.max == 0 ? 3 : (i.stars / i.max * 3).round().clamp(1, 3);
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      for (var k = 0; k < 3; k++)
        Transform.scale(
          scale: _p(t, 2.3 + k * .25, .7, Curves.elasticOut),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Icon(Icons.star_rounded,
                size: k == 1 ? 76 : 62,
                color: k < fill ? const Color(0xFFFFD84D) : Colors.white38,
                shadows: const [
                  Shadow(color: Color(0x44000000), offset: Offset(0, 3))
                ]),
          ),
        ),
    ]);
  }

  Widget _chip(String big, String small) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
            color: Colors.white.withAlpha(46),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withAlpha(80), width: 2)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(big, style: _t(22)),
          Text(small, style: _t(12, c: Colors.white70)),
        ]),
      );

  Widget _stats(double t, UnitInfo i) {
    final p = _p(t, 2.9, .5);
    return Opacity(
      opacity: p,
      child: Transform.translate(
        offset: Offset(0, 14 * (1 - p)),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _chip('${i.lessons}', 'Lessons'),
            const SizedBox(width: 12),
            _chip('${i.stars}/${i.max}', 'Stars'),
          ]),
          if (i.next.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10, left: 20, right: 20),
              child: Text('Up next: ${i.next}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(14, c: Colors.white)),
            ),
        ]),
      ),
    );
  }

  Widget _cartoon(double t) {
    final slide = _p(t, 1.0, .9, Curves.easeOutBack);
    final fade = _p(t, 1.0, .4);
    final w = widget.win;
    return Opacity(
      opacity: fade,
      child: Transform.translate(
        offset: Offset(0, (1 - slide) * 220),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 300,
              child: w.isEmpty
                  ? const AnimSvg(asset: 'assets/friends.svg', maxWidth: 300)
                  : AnimSvg(svg: _withClass(w, 'jump'), maxWidth: 300),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(double t) {
    final p = _p(t, 3.3, .5);
    return Opacity(
      opacity: p,
      child: Transform.translate(
        offset: Offset(0, 20 * (1 - p)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: GestureDetector(
            onTap: p < .8 ? null : () => Navigator.of(context).pop(),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: Color(0x33000000), offset: Offset(0, 5))
                  ]),
              child: Center(
                  child: Text('Continue',
                      style: _t(18, c: _hex(widget.info.c2)))),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(double t, double h, UnitInfo i) {
    final tsz = (h * .27).clamp(120.0, 210.0).toDouble();
    return Column(children: [
      const SizedBox(height: 6),
      _trophy(t, tsz),
      FittedBox(fit: BoxFit.scaleDown, child: _title(t)),
      _unitLine(t, i),
      const SizedBox(height: 8),
      _stars(t, i),
      const SizedBox(height: 10),
      _stats(t, i),
      Expanded(child: _cartoon(t)),
      _button(t),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.info;
    final c1 = _hex(i.c1);
    final c2 = _hex(i.c2);
    return Scaffold(
      backgroundColor: c2,
      body: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value * 3600;
          return Stack(children: [
            Positioned.fill(
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [c1, c2])))),
            Positioned.fill(child: CustomPaint(painter: _RaysPainter(t))),
            Positioned.fill(child: CustomPaint(painter: _FwPainter(t))),
            SafeArea(
                child: LayoutBuilder(
                    builder: (c, box) => _content(t, box.maxHeight, i))),
            Positioned.fill(
                child: IgnorePointer(
                    child: CustomPaint(painter: _ConfettiPainter(t, _conf)))),
          ]);
        },
      ),
    );
  }
}
