import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';

// ---------------------------------------------------------------------------
// Zing rewards: daily rewards, unit/streak chests, gift boxes (tap 3 times).
// Server: /api/rw.php  (all math is done on the server, app only displays).
// ---------------------------------------------------------------------------

const Color _navy = Color(0xFF101F35);
const Color _navy2 = Color(0xFF0A1424);
const Color _emerald = Color(0xFF08C49A);
const Color _gold = Color(0xFFFFD45C);

int _num(dynamic v) => (v as num?)?.toInt() ?? 0;

double _cl(double v, [double lo = 0.0, double hi = 1.0]) =>
    v < lo ? lo : (v > hi ? hi : v);

Map<String, dynamic> _m(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> _l(dynamic v) =>
    v is List ? v.map((e) => _m(e)).toList() : <Map<String, dynamic>>[];

String _cap(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

const TextStyle _sub = TextStyle(color: Color(0xB3FFFFFF), fontSize: 14);

// ---------------------------------------------------------------------------
// Sounds (generated in code, no asset files needed)
// ---------------------------------------------------------------------------

class _Sfx {
  static const int sr = 22050;
  static final Map<String, Uint8List> _cache = {};

  static Uint8List _wav(List<double> buf) {
    final n = buf.length;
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

  static void _addTone(
      List<double> b, double f, double d, double st, double amp) {
    final s0 = (st * sr).floor();
    final cnt = (d * sr).floor();
    for (var k = 0; k < cnt && s0 + k < b.length; k++) {
      final t = k / sr;
      final at = k < 150 ? k / 150 : 1.0;
      final env = at * math.pow(0.02, t / d);
      final w = math.sin(2 * math.pi * f * t) +
          0.3 * math.sin(4 * math.pi * f * t);
      b[s0 + k] += w * env * amp;
    }
  }

  static List<double> _tap(double f0) {
    final n = (0.2 * sr).floor();
    final b = List<double>.filled(n, 0.0);
    final rnd = math.Random(3);
    var ph = 0.0;
    for (var k = 0; k < n; k++) {
      final t = k / sr;
      final f = f0 * (1.0 + 1.2 * math.exp(-t * 40));
      ph += 2 * math.pi * f / sr;
      var v = math.sin(ph) * math.exp(-t * 18) * 0.9;
      if (k < 260) {
        v += (rnd.nextDouble() * 2 - 1) * (1 - k / 260) * 0.5;
      }
      b[k] = v;
    }
    return b;
  }

  static List<double> _open() {
    final n = (2.4 * sr).floor();
    final b = List<double>.filled(n, 0.0);
    final rnd = math.Random(11);
    var lp = 0.0;
    final wn = (0.5 * sr).floor();
    for (var k = 0; k < wn && k < n; k++) {
      final a = 0.06 + 0.5 * k / wn;
      lp = lp * (1 - a) + (rnd.nextDouble() * 2 - 1) * a;
      b[k] += lp * math.sin(math.pi * k / wn) * 0.9;
    }
    _addTone(b, 1046.5, 0.9, 0.30, 0.18);
    _addTone(b, 1318.5, 0.9, 0.42, 0.18);
    _addTone(b, 1568.0, 0.9, 0.54, 0.18);
    _addTone(b, 2093.0, 1.4, 0.66, 0.2);
    for (var c = 0; c < 70; c++) {
      final st = 0.35 + rnd.nextDouble() * 1.7;
      final s0 = (st * sr).floor();
      final cnt = (0.03 * sr).floor();
      final gain = 0.22 * (1 - (st - 0.35) / 2.0);
      for (var k = 0; k < cnt && s0 + k < n; k++) {
        b[s0 + k] +=
            (rnd.nextDouble() * 2 - 1) * math.pow(0.03, k / cnt) * gain;
      }
    }
    return b;
  }

  static List<double> _coin() {
    final n = (0.5 * sr).floor();
    final b = List<double>.filled(n, 0.0);
    _addTone(b, 1318.5, 0.12, 0.0, 0.3);
    _addTone(b, 1760.0, 0.34, 0.08, 0.3);
    return b;
  }

  static Future<void> _play(String key, List<double> Function() make) async {
    try {
      final bytes = _cache.putIfAbsent(key, () => _wav(make()));
      final p = AudioPlayer();
      p.onPlayerComplete.first.then((_) => p.dispose());
      await p.play(BytesSource(bytes));
    } catch (_) {}
  }

  static Future<void> tap(int n) => _play(
      'tap$n', () => _tap(n <= 1 ? 150.0 : (n == 2 ? 190.0 : 240.0)));
  static Future<void> open() => _play('open', _open);
  static Future<void> coin() => _play('coin', _coin);
}

// ---------------------------------------------------------------------------
// Icons
// ---------------------------------------------------------------------------

class _GemPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final r = Rect.fromLTWH(0, 0, w, h);
    final top = Path()
      ..moveTo(w * 0.26, h * 0.10)
      ..lineTo(w * 0.74, h * 0.10)
      ..lineTo(w * 0.97, h * 0.36)
      ..lineTo(w * 0.03, h * 0.36)
      ..close();
    final bot = Path()
      ..moveTo(w * 0.03, h * 0.36)
      ..lineTo(w * 0.97, h * 0.36)
      ..lineTo(w * 0.5, h * 0.94)
      ..close();
    c.drawPath(
        bot,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF14E0B4), Color(0xFF04705A)]).createShader(r));
    c.drawPath(
        top,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFB9FFEA), Color(0xFF2EEAC0)]).createShader(r));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.03
      ..color = const Color(0x66FFFFFF);
    c.drawLine(Offset(w * 0.38, h * 0.36), Offset(w * 0.5, h * 0.94), line);
    c.drawLine(Offset(w * 0.62, h * 0.36), Offset(w * 0.5, h * 0.94), line);
    c.drawLine(Offset(w * 0.38, h * 0.10), Offset(w * 0.30, h * 0.36), line);
    c.drawLine(Offset(w * 0.62, h * 0.10), Offset(w * 0.70, h * 0.36), line);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BoltPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Path()
      ..moveTo(w * 0.58, h * 0.04)
      ..lineTo(w * 0.18, h * 0.56)
      ..lineTo(w * 0.46, h * 0.56)
      ..lineTo(w * 0.38, h * 0.96)
      ..lineTo(w * 0.84, h * 0.38)
      ..lineTo(w * 0.55, h * 0.38)
      ..close();
    c.drawPath(
        p,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF1B0), Color(0xFFFFB820)])
              .createShader(Rect.fromLTWH(0, 0, w, h)));
    c.drawPath(
        p,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.04
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFFC98A12));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GemIcon extends StatelessWidget {
  final double size;
  const _GemIcon([this.size = 24]);
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _GemPainter());
}

class _BoltIcon extends StatelessWidget {
  final double size;
  const _BoltIcon([this.size = 24]);
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size), painter: _BoltPainter());
}

// ---------------------------------------------------------------------------
// The gift box (hero of the screen)
// ---------------------------------------------------------------------------

class _BoxPainter extends CustomPainter {
  final bool big;
  final double lid; // 0 closed .. 1 fully open
  final double glow; // 0..1
  final double t; // 0..1 looping, drives sparkle twinkle
  _BoxPainter(this.big, this.lid, this.glow, this.t);

  @override
  void paint(Canvas c, Size sz) {
    final s = sz.shortestSide;
    c.save();
    c.translate((sz.width - s) / 2, (sz.height - s) / 2);

    final c1 = big ? const Color(0xFF4A74B8) : const Color(0xFF2EEAC0);
    final c2 = big ? const Color(0xFF2A4C80) : const Color(0xFF08C49A);
    final c3 = big ? const Color(0xFF14264A) : const Color(0xFF046B58);
    const g1 = Color(0xFFFFF3B8);
    const g2 = Color(0xFFFFD45C);
    const g3 = Color(0xFFD99A1E);

    // glow behind the box
    if (glow > 0) {
      final center = Offset(s * 0.5, s * 0.52);
      final rect = Rect.fromCircle(center: center, radius: s * 0.62);
      c.drawCircle(
          center,
          s * 0.62,
          Paint()
            ..shader = RadialGradient(colors: [
              _gold.withAlpha((150 * _cl(glow)).round()),
              _gold.withAlpha(0)
            ]).createShader(rect));
    }

    // ground shadow
    c.drawOval(
        Rect.fromCenter(
            center: Offset(s * 0.5, s * 0.9), width: s * 0.66, height: s * 0.09),
        Paint()
          ..color = const Color(0x55000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));

    // body
    final body = RRect.fromRectAndRadius(
        Rect.fromLTRB(s * 0.2, s * 0.48, s * 0.8, s * 0.88),
        Radius.circular(s * 0.04));
    c.save();
    c.clipRRect(body);
    c.drawRect(
        body.outerRect,
        Paint()
          ..shader = LinearGradient(
                  colors: [c3, c2, c1, c2, c3],
                  stops: const [0.0, 0.22, 0.42, 0.78, 1.0])
              .createShader(body.outerRect));
    final shade = Rect.fromLTRB(s * 0.2, s * 0.48, s * 0.8, s * 0.6);
    c.drawRect(
        shade,
        Paint()
          ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0x88000000), Color(0x00000000)]).createShader(shade));
    final rib = Rect.fromLTRB(s * 0.455, s * 0.48, s * 0.545, s * 0.88);
    c.drawRect(
        rib,
        Paint()
          ..shader = const LinearGradient(
              colors: [g3, g2, g1, g2, g3],
              stops: [0.0, 0.25, 0.45, 0.75, 1.0]).createShader(rib));
    c.drawRect(Rect.fromLTRB(s * 0.225, s * 0.5, s * 0.255, s * 0.86),
        Paint()..color = const Color(0x30FFFFFF));
    c.restore();

    // light coming out of the open box
    if (lid > 0.02) {
      final inner = Rect.fromLTRB(s * 0.215, s * 0.455, s * 0.785, s * 0.505);
      c.drawOval(inner, Paint()..color = const Color(0xFF2A1A00));
      c.drawOval(inner.deflate(s * 0.012),
          Paint()..color = _gold.withAlpha((230 * _cl(lid)).round()));
      final beam = Path()
        ..moveTo(s * 0.27, s * 0.48)
        ..lineTo(s * 0.73, s * 0.48)
        ..lineTo(s * 1.0, -s * 0.25)
        ..lineTo(s * 0.0, -s * 0.25)
        ..close();
      final br = Rect.fromLTRB(0, -s * 0.25, s, s * 0.48);
      c.drawPath(
          beam,
          Paint()
            ..shader = LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  _gold.withAlpha((170 * _cl(lid)).round()),
                  _gold.withAlpha(0)
                ]).createShader(br));
    }

    // lid + bow (lifts and tilts when opening)
    c.save();
    c.translate(s * 0.5, s * 0.43);
    c.rotate(-0.35 * lid);
    c.translate(-s * 0.5, -s * 0.43 - lid * s * 0.42);

    final lidR = RRect.fromRectAndRadius(
        Rect.fromLTRB(s * 0.15, s * 0.36, s * 0.85, s * 0.50),
        Radius.circular(s * 0.035));
    c.drawRRect(
        lidR.shift(Offset(0, s * 0.012)), Paint()..color = const Color(0x55000000));
    c.drawRRect(
        lidR,
        Paint()
          ..shader = LinearGradient(
                  colors: [c3, c2, c1, c2, c3],
                  stops: const [0.0, 0.2, 0.4, 0.8, 1.0])
              .createShader(lidR.outerRect));
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTRB(s * 0.17, s * 0.37, s * 0.83, s * 0.395),
            Radius.circular(s * 0.015)),
        Paint()..color = const Color(0x40FFFFFF));
    final lr = Rect.fromLTRB(s * 0.455, s * 0.36, s * 0.545, s * 0.50);
    c.drawRect(
        lr,
        Paint()
          ..shader = const LinearGradient(
              colors: [g3, g2, g1, g2, g3],
              stops: [0.0, 0.25, 0.45, 0.75, 1.0]).createShader(lr));

    Path loopP(double d) {
      return Path()
        ..moveTo(s * 0.5, s * 0.36)
        ..cubicTo(s * (0.5 - d * 0.04), s * 0.17, s * (0.5 - d * 0.30),
            s * 0.10, s * (0.5 - d * 0.27), s * 0.25)
        ..cubicTo(s * (0.5 - d * 0.245), s * 0.355, s * (0.5 - d * 0.10),
            s * 0.38, s * 0.5, s * 0.36)
        ..close();
    }

    final bowRect = Rect.fromLTRB(s * 0.2, s * 0.1, s * 0.8, s * 0.38);
    for (final d in [1.0, -1.0]) {
      final p = loopP(d);
      c.drawPath(
          p,
          Paint()
            ..shader = const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [g1, g2, g3]).createShader(bowRect));
      c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = s * 0.008
            ..color = const Color(0xFFB27A12));
      c.save();
      c.translate(s * 0.5, s * 0.36);
      c.scale(0.58);
      c.translate(-s * 0.5, -s * 0.36);
      c.drawPath(p, Paint()..color = const Color(0x55B27A12));
      c.restore();
    }
    final kc = Offset(s * 0.5, s * 0.365);
    c.drawCircle(
        kc,
        s * 0.052,
        Paint()
          ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.3),
              colors: [g1, g2, g3]).createShader(
              Rect.fromCircle(center: kc, radius: s * 0.052)));
    c.drawCircle(
        kc,
        s * 0.052,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.006
          ..color = const Color(0xFFB27A12));
    c.restore();

    // twinkling sparkles
    void star(double cx, double cy, double r, double ph) {
      final k = (math.sin(t * 2 * math.pi + ph) + 1) / 2;
      final rr = r * (0.4 + 0.6 * k);
      final p = Path()
        ..moveTo(cx, cy - rr)
        ..quadraticBezierTo(cx, cy, cx + rr, cy)
        ..quadraticBezierTo(cx, cy, cx, cy + rr)
        ..quadraticBezierTo(cx, cy, cx - rr, cy)
        ..quadraticBezierTo(cx, cy, cx, cy - rr)
        ..close();
      c.drawPath(
          p, Paint()..color = Colors.white.withAlpha((120 + 135 * k).round()));
    }

    star(s * 0.14, s * 0.30, s * 0.07, 0.0);
    star(s * 0.88, s * 0.44, s * 0.055, 2.0);
    star(s * 0.80, s * 0.12, s * 0.05, 4.0);
    star(s * 0.22, s * 0.74, s * 0.045, 1.0);
    c.restore();
  }

  @override
  bool shouldRepaint(covariant _BoxPainter o) =>
      o.lid != lid || o.glow != glow || o.t != t || o.big != big;
}

class _Box extends StatelessWidget {
  final bool big;
  final double lid, glow, t, size;
  const _Box(
      {required this.big,
      this.lid = 0.0,
      this.glow = 0.0,
      this.t = 0.0,
      this.size = 120});
  @override
  Widget build(BuildContext context) => SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _BoxPainter(big, lid, glow, t)));
}

// ---------------------------------------------------------------------------
// Burst of confetti / stars when the box opens
// ---------------------------------------------------------------------------

class _Particle {
  final double vx, vy, size, rot, spin;
  final int kind;
  final Color color;
  const _Particle(
      this.vx, this.vy, this.size, this.rot, this.spin, this.kind, this.color);
}

List<_Particle> _makeParticles(math.Random r, int n) {
  const cols = [
    Color(0xFFFFD45C),
    Color(0xFF08C49A),
    Color(0xFFFFFFFF),
    Color(0xFFFF7A59),
    Color(0xFF6FA8FF)
  ];
  return List<_Particle>.generate(
      n,
      (i) => _Particle(
          (r.nextDouble() * 2 - 1) * 0.9,
          -0.5 - r.nextDouble() * 1.3,
          5 + r.nextDouble() * 8,
          r.nextDouble() * 6.28,
          (r.nextDouble() * 2 - 1) * 8,
          r.nextInt(3),
          cols[r.nextInt(cols.length)]));
}

class _BurstPainter extends CustomPainter {
  final List<_Particle> ps;
  final double t; // 0..1
  final Offset origin;
  _BurstPainter(this.ps, this.t, this.origin);

  @override
  void paint(Canvas c, Size s) {
    for (final p in ps) {
      final x = origin.dx + p.vx * t * s.width * 0.9;
      final y = origin.dy + (p.vy * t + 1.5 * t * t) * s.height * 0.8;
      final a = t < 0.7 ? 1.0 : _cl((1 - t) / 0.3);
      final paint = Paint()..color = p.color.withAlpha((255 * a).round());
      if (p.kind == 0) {
        c.drawCircle(Offset(x, y), p.size * 0.5, paint);
      } else if (p.kind == 1) {
        final r = p.size * 0.9;
        final path = Path()
          ..moveTo(x, y - r)
          ..quadraticBezierTo(x, y, x + r, y)
          ..quadraticBezierTo(x, y, x, y + r)
          ..quadraticBezierTo(x, y, x - r, y)
          ..quadraticBezierTo(x, y, x, y - r)
          ..close();
        c.drawPath(path, paint);
      } else {
        c.save();
        c.translate(x, y);
        c.rotate(p.rot + p.spin * t);
        c.drawRect(
            Rect.fromCenter(
                center: Offset.zero, width: p.size, height: p.size * 0.55),
            paint);
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter o) => o.t != t;
}

// ---------------------------------------------------------------------------
// Reward items (gems / xp / gift) shown after claiming or opening
// ---------------------------------------------------------------------------

class _Item {
  final String kind; // gems | xp | gift
  final int n;
  final String tag; // for gift: chest | big
  const _Item(this.kind, this.n, [this.tag = '']);
}

List<_Item> _itemsOf(Map<String, dynamic> r) {
  final out = <_Item>[];
  if (_num(r['gems']) > 0) out.add(_Item('gems', _num(r['gems'])));
  if (_num(r['xp']) > 0) out.add(_Item('xp', _num(r['xp'])));
  if (r['gift'] != null) out.add(_Item('gift', 1, r['gift'].toString()));
  return out;
}

String _rewardText(Map<String, dynamic> r) {
  final parts = <String>[];
  if (_num(r['gems']) > 0) parts.add('${_num(r['gems'])} almasi');
  if (_num(r['xp']) > 0) parts.add('${_num(r['xp'])} XP');
  if (r['gift'] != null) parts.add('sanduku');
  return parts.join(' + ');
}

Widget _itemIcon(_Item it, double size) {
  if (it.kind == 'gems') return _GemIcon(size);
  if (it.kind == 'xp') return _BoltIcon(size);
  return _Box(big: it.tag == 'big', size: size);
}

class _ItemCard extends StatelessWidget {
  final _Item it;
  final int shown;
  const _ItemCard(this.it, this.shown);
  @override
  Widget build(BuildContext context) {
    final label =
        it.kind == 'gems' ? 'Almasi' : (it.kind == 'xp' ? 'XP' : 'Sanduku');
    final txt = it.kind == 'gift' ? 'Mpya!' : '+$shown';
    return Container(
      width: 104,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      decoration: BoxDecoration(
        color: const Color(0x22FFFFFF),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0x66FFD45C), width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _itemIcon(it, 58),
          const SizedBox(height: 6),
          Text(txt,
              style: const TextStyle(
                  color: _gold, fontSize: 24, fontWeight: FontWeight.w900)),
          Text(label, style: _sub),
        ],
      ),
    );
  }
}

class _RewardDialog extends StatelessWidget {
  final List<_Item> items;
  const _RewardDialog(this.items);
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _navy,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (context, v, child) => Transform.scale(scale: v, child: child),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Umepata zawadi!',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                children: [for (final it in items) _ItemCard(it, it.n)],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: _emerald,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16))),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Sawa',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Gift opening screen: tap the box 3 times, it shakes harder, then bursts
// ---------------------------------------------------------------------------

class GiftOpenPage extends StatefulWidget {
  final int giftId;
  final bool big;
  const GiftOpenPage({super.key, required this.giftId, required this.big});
  @override
  State<GiftOpenPage> createState() => _GiftOpenPageState();
}

class _GiftOpenPageState extends State<GiftOpenPage>
    with TickerProviderStateMixin {
  late AnimationController _idle;
  late AnimationController _shake;
  late AnimationController _open;
  late AnimationController _rc;
  final List<_Particle> _ps = _makeParticles(math.Random(), 70);
  int _taps = 0;
  bool _busy = false;
  bool _opened = false;
  bool _done = false;
  String _err = '';
  Map<String, dynamic> _reward = {};

  @override
  void initState() {
    super.initState();
    _idle = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600))
      ..repeat();
    _shake = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 520));
    _open = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800));
    _rc = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
  }

  @override
  void dispose() {
    _idle.dispose();
    _shake.dispose();
    _open.dispose();
    _rc.dispose();
    super.dispose();
  }

  Future<void> _tap() async {
    if (_busy || _opened) return;
    setState(() {
      _taps++;
      _err = '';
    });
    _Sfx.tap(_taps);
    HapticFeedback.mediumImpact();
    _shake.forward(from: 0.0);
    if (_taps < 3) return;

    _busy = true;
    final r = await Api.post('/api/rw.php', {'a': 'open', 'id': widget.giftId});
    if (!mounted) return;
    if (r['ok'] == true) {
      _reward = _m(r['reward']);
      _busy = false;
      setState(() => _opened = true);
      _Sfx.open();
      HapticFeedback.heavyImpact();
      _open.forward(from: 0.0);
      final its = _itemsOf(_reward);
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        _rc.forward(from: 0.0).whenComplete(() {
          if (mounted) setState(() => _done = true);
        });
      });
      for (var i = 0; i < its.length; i++) {
        Future.delayed(Duration(milliseconds: 1000 + i * 390), () {
          if (mounted) _Sfx.coin();
        });
      }
    } else {
      setState(() {
        _busy = false;
        _taps = 2;
        _err = (r['error'] ?? 'Hakuna mtandao. Jaribu tena.').toString();
      });
    }
  }

  Widget _dots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 5),
            width: i < _taps ? 26.0 : 14.0,
            height: 14,
            decoration: BoxDecoration(
              color: i < _taps ? _gold : const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
      ],
    );
  }

  Widget _boxArea(double bs) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _tap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_idle, _shake, _open]),
        builder: (context, _) {
          final sh = _shake.value;
          final ang = math.sin(sh * math.pi * 5) * (0.05 + 0.05 * _taps) * (1 - sh);
          final sc = 1.0 + (0.08 + 0.04 * _taps) * math.sin(sh * math.pi);
          final bob = math.sin(_idle.value * 2 * math.pi) * 6;
          final lid =
              Curves.easeOutCubic.transform(_cl(_open.value * 2.2));
          final glow = _opened
              ? 1.0
              : _cl(_taps * 0.3 + 0.1 * math.sin(_idle.value * 2 * math.pi));
          return Transform.translate(
            offset: Offset(0, bob),
            child: Transform.rotate(
              angle: ang,
              child: Transform.scale(
                scale: sc,
                child: SizedBox(
                  width: bs,
                  height: bs,
                  child: CustomPaint(
                      painter: _BoxPainter(widget.big, lid, glow, _idle.value)),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _hint() {
    final msg = _taps == 0
        ? 'Gusa sanduku mara 3!'
        : (_taps == 1 ? 'Vizuri! Gusa tena!' : 'Mara ya mwisho!');
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedBuilder(
          animation: _idle,
          builder: (context, _) => Opacity(
            opacity: 0.6 + 0.4 * math.sin(_idle.value * 2 * math.pi).abs(),
            child: Text(_busy ? 'Inafungua...' : msg,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
          ),
        ),
        if (_err.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_err,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFFF8A80), fontSize: 14)),
          ),
      ],
    );
  }

  Widget _revealCard(_Item it, int i) {
    final p = _cl((_rc.value - i * 0.28) / 0.5);
    final sc = Curves.elasticOut.transform(p);
    final shown = (it.n * Curves.easeOut.transform(p)).round();
    return Opacity(
      opacity: _cl(p * 2),
      child: Transform.scale(scale: sc, child: _ItemCard(it, shown)),
    );
  }

  Widget _rewardRow() {
    final its = _itemsOf(_reward);
    return AnimatedBuilder(
      animation: _rc,
      builder: (context, _) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [for (var i = 0; i < its.length; i++) _revealCard(its[i], i)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bs = math.min(size.width * 0.72, 300.0);
    return Scaffold(
      backgroundColor: _navy2,
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.2),
                  radius: 1.1,
                  colors: [Color(0xFF1C3558), _navy2],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white70, size: 28),
                    onPressed:
                        _busy ? null : () => Navigator.of(context).pop(_opened),
                  ),
                ),
                Text(_opened ? 'Hongera!' : 'Sanduku la zawadi!',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 10),
                if (_opened) const SizedBox(height: 14) else _dots(),
                Expanded(child: Center(child: _boxArea(bs))),
                SizedBox(height: 170, child: _opened ? _rewardRow() : _hint()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: _done
                      ? SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                                backgroundColor: _emerald,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18))),
                            onPressed: () => Navigator.of(context).pop(true),
                            child: const Text('Sawa',
                                style: TextStyle(
                                    fontSize: 20, fontWeight: FontWeight.w900)),
                          ),
                        )
                      : const SizedBox(height: 54),
                ),
              ],
            ),
          ),
          if (_opened)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _open,
                  builder: (context, _) => CustomPaint(
                    painter: _BurstPainter(
                        _ps, _open.value, Offset(size.width * 0.5, size.height * 0.40)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Rewards page
// ---------------------------------------------------------------------------

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});
  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage>
    with SingleTickerProviderStateMixin {
  Map<String, dynamic> _s = {};
  bool _loading = true;
  bool _claiming = false;
  String _err = '';
  late AnimationController _t;

  @override
  void initState() {
    super.initState();
    _t = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat();
    _load();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await Api.get('/api/rw.php?a=state');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (r['ok'] == true) {
        _s = r;
        _err = '';
      } else {
        _err = (r['error'] ?? 'Hakuna mtandao').toString();
      }
    });
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _claim(Map<String, dynamic> body) async {
    if (_claiming) return;
    setState(() => _claiming = true);
    final r = await Api.post('/api/rw.php', body);
    if (!mounted) return;
    setState(() => _claiming = false);
    if (r['ok'] == true) {
      _Sfx.coin();
      HapticFeedback.mediumImpact();
      setState(() => _s = _m(r['state']));
      await showDialog<void>(
        context: context,
        builder: (_) => _RewardDialog(_itemsOf(_m(r['reward']))),
      );
    } else {
      _snack((r['error'] ?? 'Imeshindikana. Jaribu tena.').toString());
      _load();
    }
  }

  Future<void> _openGift(Map<String, dynamic> g) async {
    await Navigator.of(context).push(MaterialPageRoute<bool>(
      fullscreenDialog: true,
      builder: (_) =>
          GiftOpenPage(giftId: _num(g['id']), big: g['kind'] == 'big'),
    ));
    if (mounted) _load();
  }

  Widget _card({required Widget child}) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0x1AFFFFFF),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x22FFFFFF)),
        ),
        child: child,
      );

  Widget _section(String title, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            child,
          ],
        ),
      );

  Widget _pill(Widget icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0x22FFFFFF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 6),
            Text(text,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900)),
          ],
        ),
      );

  Widget _btn(String label, VoidCallback? onTap) => ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: _emerald,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0x33FFFFFF),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onTap,
        child: Text(label,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
      );

  Widget _top() => Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          const Expanded(
            child: Text('Zawadi',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900)),
          ),
          _pill(const _GemIcon(22), '${_num(_s['gems'])}'),
          const SizedBox(width: 12),
        ],
      );

  Widget _levelCard() {
    final lv = _num(_s['level']);
    final inx = _num(_s['lvl_xp']);
    final need = math.max(1, _num(_s['lvl_need']));
    return _card(
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient:
                  LinearGradient(colors: [_gold, Color(0xFFFFA726)]),
            ),
            child: Text('$lv',
                style: const TextStyle(
                    color: _navy, fontSize: 30, fontWeight: FontWeight.w900)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ngazi $lv',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _cl(inx / need),
                    minHeight: 12,
                    backgroundColor: const Color(0x33FFFFFF),
                    valueColor: const AlwaysStoppedAnimation<Color>(_emerald),
                  ),
                ),
                const SizedBox(height: 6),
                Text('$inx / $need XP kufika ngazi ijayo', style: _sub),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            children: [
              const Icon(Icons.local_fire_department_rounded,
                  color: Color(0xFFFF9800), size: 32),
              Text('${_num(_s['streak'])}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dayCard(int day, Map<String, dynamic> r, bool claimed, bool today) {
    final hasGift = r['gift'] != null;
    final Widget icon = hasGift
        ? _Box(big: r['gift'] == 'big', size: 44)
        : (_num(r['gems']) > 0 ? const _GemIcon(34) : const _BoltIcon(34));
    final amt = _num(r['gems']) > 0 ? _num(r['gems']) : _num(r['xp']);
    return Container(
      width: 74,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: today ? const Color(0x33FFD45C) : const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: today ? _gold : const Color(0x22FFFFFF),
            width: today ? 2.5 : 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Siku $day',
              style: TextStyle(
                  color: today ? _gold : const Color(0xB3FFFFFF),
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
          Opacity(opacity: claimed ? 0.35 : 1.0, child: icon),
          claimed
              ? const Icon(Icons.check_circle_rounded, color: _emerald, size: 22)
              : Text('+$amt',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _daily() {
    final d = _m(_s['daily']);
    final cycle = _l(d['cycle']);
    final pos = _num(d['pos']);
    final done = _num(d['done']);
    final can = d['can'] == true;
    return _section(
      'Zawadi ya kila siku',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 124,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: cycle.length,
              separatorBuilder: (context, i) => const SizedBox(width: 8),
              itemBuilder: (context, i) =>
                  _dayCard(i + 1, cycle[i], i < done, can && i == pos),
            ),
          ),
          const SizedBox(height: 12),
          if (can)
            SizedBox(
              width: double.infinity,
              child: _btn('Dai zawadi ya leo',
                  _claiming ? null : () => _claim({'a': 'daily'})),
            )
          else
            const Text('Umedai leo. Rudi kesho kwa zawadi nyingine!',
                style: _sub),
        ],
      ),
    );
  }

  Widget _gifts() {
    final g = _l(_s['gifts']);
    return _section(
      'Masanduku yako (${g.length})',
      g.isEmpty
          ? const Text(
              'Hakuna sanduku sasa. Maliza unit na dumisha mfululizo wa siku kupata zaidi!',
              style: _sub)
          : SizedBox(
              height: 142,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: g.length,
                separatorBuilder: (context, i) => const SizedBox(width: 10),
                itemBuilder: (context, i) => GestureDetector(
                  onTap: () => _openGift(g[i]),
                  child: Column(
                    children: [
                      AnimatedBuilder(
                        animation: _t,
                        builder: (context, _) => Transform.rotate(
                          angle: math.sin(_t.value * 2 * math.pi + i) * 0.06,
                          child: _Box(
                              big: g[i]['kind'] == 'big', size: 104, t: _t.value),
                        ),
                      ),
                      const Text('Gusa kufungua',
                          style: TextStyle(
                              color: _gold,
                              fontSize: 13,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _units() {
    final u = _l(_s['units']);
    if (u.isEmpty) return const SizedBox.shrink();
    return _section(
      'Umemaliza unit!',
      Column(
        children: [
          for (final e in u)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _card(
                child: Row(
                  children: [
                    const _Box(big: false, size: 54),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Unit ${_num(e['u'])} imekamilika',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900)),
                          Text(
                              '${_cap((e['subject'] ?? '').toString())} • Form ${_num(e['f'])}',
                              style: _sub),
                          Text(_rewardText(_m(e['reward'])),
                              style: const TextStyle(
                                  color: _gold,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    _btn(
                        'Dai',
                        _claiming
                            ? null
                            : () => _claim({'a': 'unit', 'k': e['key']})),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _streaks() {
    final st = _l(_s['streaks']);
    final streak = _num(_s['streak']);
    return _section(
      'Zawadi za mfululizo (siku $streak)',
      Column(
        children: [
          for (final e in st)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _card(
                child: Row(
                  children: [
                    Icon(Icons.local_fire_department_rounded,
                        color: e['claimed'] == true
                            ? const Color(0x55FFFFFF)
                            : const Color(0xFFFF9800),
                        size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Siku ${_num(e['n'])} mfululizo',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900)),
                          Text(_rewardText(_m(e['reward'])), style: _sub),
                        ],
                      ),
                    ),
                    if (e['claimed'] == true)
                      const Icon(Icons.check_circle_rounded,
                          color: _emerald, size: 26)
                    else if (e['can'] == true)
                      _btn(
                          'Dai',
                          _claiming
                              ? null
                              : () => _claim({'a': 'streak', 'n': e['n']}))
                    else
                      Text('$streak/${_num(e['n'])}', style: _sub),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator(color: _emerald));
    } else if (_s.isEmpty) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_err.isEmpty ? 'Imeshindikana kupakia' : _err, style: _sub),
            const SizedBox(height: 12),
            _btn('Jaribu tena', () {
              setState(() => _loading = true);
              _load();
            }),
          ],
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
          children: [
            _levelCard(),
            const SizedBox(height: 20),
            _daily(),
            _gifts(),
            _units(),
            _streaks(),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: _navy,
      body: SafeArea(
        child: Column(
          children: [
            _top(),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small button for the home header: shows a badge when something can be claimed
// ---------------------------------------------------------------------------

class RewardsButton extends StatefulWidget {
  const RewardsButton({super.key});
  @override
  State<RewardsButton> createState() => _RewardsButtonState();
}

class _RewardsButtonState extends State<RewardsButton>
    with SingleTickerProviderStateMixin {
  int _badge = 0;
  late AnimationController _t;

  @override
  void initState() {
    super.initState();
    _t = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat();
    _load();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/rw.php?a=state');
      if (!mounted || r['ok'] != true) return;
      var b = 0;
      if (_m(r['daily'])['can'] == true) b++;
      b += _l(r['units']).length;
      for (final s in _l(r['streaks'])) {
        if (s['can'] == true) b++;
      }
      b += _l(r['gifts']).length;
      setState(() => _badge = b);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const RewardsPage()));
        if (mounted) _load();
      },
      child: SizedBox(
        width: 52,
        height: 48,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(
              child: AnimatedBuilder(
                animation: _t,
                builder: (context, _) => Transform.rotate(
                  angle: _badge > 0
                      ? math.sin(_t.value * 2 * math.pi * 2) * 0.12
                      : 0.0,
                  child: _Box(big: false, size: 42, t: _t.value),
                ),
              ),
            ),
            if (_badge > 0)
              Positioned(
                right: 2,
                top: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF4B4B),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('$_badge',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w900)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
