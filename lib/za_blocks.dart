import 'stats.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'api.dart';

const _zaPalette = [
  Color(0xFF9B5DE5),
  Color(0xFF3B82F6),
  Color(0xFFF59E0B),
  Color(0xFF10B981),
  Color(0xFFEF4444),
];
const _ink = Color(0xFF2B2B3C);

class ZaBlock extends StatelessWidget {
  final String name;
  final String code;
  final Widget fallback;
  const ZaBlock(
      {super.key,
      required this.name,
      required this.code,
      required this.fallback});

  @override
  Widget build(BuildContext context) {
    final n = name.trim().toLowerCase();
    try {
      if (n == 'graph') {
        final m = jsonDecode(code);
        if (m is Map<String, dynamic>) return ZaGraph(spec: m);
      } else if (n == 'flashcards') {
        final m = jsonDecode(code);
        if (m is Map<String, dynamic> && m['cards'] is List) {
          return ZaFlashcards(spec: m);
        }
      } else if (n == 'quiz') {
        final m = jsonDecode(code);
        if (m is Map<String, dynamic> && m['questions'] is List) {
          return ZaQuiz(spec: m);
        }
      }
    } catch (_) {}
    return fallback;
  }
}

double _num(dynamic v, double d) {
  if (v is num) return v.toDouble();
  return double.tryParse(v?.toString() ?? '') ?? d;
}

String _fmt(double v) {
  if (v.abs() < 1e-9) return '0';
  if ((v - v.roundToDouble()).abs() < 1e-9) return v.round().toString();
  var s = v.toStringAsFixed(2);
  while (s.endsWith('0')) {
    s = s.substring(0, s.length - 1);
  }
  if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  return s;
}

// ---------- tiny safe maths parser for y = f(x) ----------
class _Expr {
  final String s;
  int i = 0;
  double _x = 0;
  _Expr(String src)
      : s = src
            .replaceAll(' ', '')
            .replaceAll('−', '-')
            .replaceAll('×', '*')
            .replaceAll('**', '^')
            .toLowerCase();

  double eval(double x) {
    _x = x;
    i = 0;
    final v = _sum();
    if (i != s.length) throw const FormatException('bad expression');
    return v;
  }

  bool _alpha(String c) => RegExp(r'[a-z]').hasMatch(c);
  bool _digit(String c) => RegExp(r'[0-9.]').hasMatch(c);

  double _sum() {
    var v = _term();
    while (i < s.length && (s[i] == '+' || s[i] == '-')) {
      final op = s[i++];
      final r = _term();
      v = op == '+' ? v + r : v - r;
    }
    return v;
  }

  double _term() {
    var v = _unary();
    while (i < s.length) {
      final c = s[i];
      if (c == '*') {
        i++;
        v *= _unary();
      } else if (c == '/') {
        i++;
        v /= _unary();
      } else if (c == '(' || _alpha(c)) {
        v *= _pow();
      } else {
        break;
      }
    }
    return v;
  }

  double _unary() {
    if (i < s.length && s[i] == '-') {
      i++;
      return -_unary();
    }
    if (i < s.length && s[i] == '+') {
      i++;
      return _unary();
    }
    return _pow();
  }

  double _pow() {
    final b = _atom();
    if (i < s.length && s[i] == '^') {
      i++;
      final e = _signedPow();
      return math.pow(b, e).toDouble();
    }
    return b;
  }

  double _signedPow() {
    if (i < s.length && s[i] == '-') {
      i++;
      return -_signedPow();
    }
    if (i < s.length && s[i] == '+') {
      i++;
      return _signedPow();
    }
    return _pow();
  }

  double _atom() {
    if (i >= s.length) throw const FormatException('end');
    final c = s[i];
    if (c == '(') {
      i++;
      final v = _sum();
      if (i >= s.length || s[i] != ')') throw const FormatException('paren');
      i++;
      return v;
    }
    if (_digit(c)) {
      final st = i;
      while (i < s.length && _digit(s[i])) {
        i++;
      }
      return double.parse(s.substring(st, i));
    }
    if (_alpha(c)) {
      final st = i;
      while (i < s.length && _alpha(s[i])) {
        i++;
      }
      final w = s.substring(st, i);
      if (w == 'x') return _x;
      if (w == 'pi') return math.pi;
      if (w == 'e') return math.e;
      if (i < s.length && s[i] == '(') {
        i++;
        final a = _sum();
        if (i >= s.length || s[i] != ')') throw const FormatException('paren');
        i++;
        switch (w) {
          case 'sin':
            return math.sin(a);
          case 'cos':
            return math.cos(a);
          case 'tan':
            return math.tan(a);
          case 'asin':
            return math.asin(a);
          case 'acos':
            return math.acos(a);
          case 'atan':
            return math.atan(a);
          case 'sqrt':
            return math.sqrt(a);
          case 'abs':
            return a.abs();
          case 'ln':
            return math.log(a);
          case 'log':
            return math.log(a) / math.ln10;
          case 'exp':
            return math.exp(a);
          default:
            break;
        }
      }
      throw FormatException('unknown $w');
    }
    throw FormatException('unexpected $c');
  }
}

// ---------- graph ----------
class ZaGraph extends StatelessWidget {
  final Map<String, dynamic> spec;
  const ZaGraph({super.key, required this.spec});

  @override
  Widget build(BuildContext context) {
    final title = (spec['title'] ?? '').toString();
    final fns = spec['functions'] is List
        ? (spec['functions'] as List).whereType<Map>().toList()
        : <Map>[];
    final legend = <Widget>[];
    for (var i = 0; i < fns.length; i++) {
      final lab = (fns[i]['label'] ?? fns[i]['expr'] ?? '').toString();
      if (lab.isEmpty) continue;
      legend.add(Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 16,
            height: 4,
            decoration: BoxDecoration(
                color: _zaPalette[i % _zaPalette.length],
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 6),
        Text(lab,
            style: const TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: _ink)),
      ]));
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE3DAF5))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(left: 6, bottom: 8),
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, color: _ink))),
        AspectRatio(
            aspectRatio: 1.1,
            child: CustomPaint(
                painter: _GraphPainter(spec), size: Size.infinite)),
        if (legend.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(left: 6, top: 8),
              child: Wrap(spacing: 14, runSpacing: 4, children: legend)),
      ]),
    );
  }
}

class _GraphPainter extends CustomPainter {
  final Map<String, dynamic> spec;
  _GraphPainter(this.spec);

  List<Map<String, dynamic>> _list(String k) {
    final v = spec[k];
    if (v is! List) return [];
    return v
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  List<double> _auto(List<double> v) {
    if (v.length <= 1) return [-10, 10];
    final lo = v.reduce(math.min);
    final hi = v.reduce(math.max);
    final pad = math.max((hi - lo) * 0.15, 1.0);
    return [lo - pad, hi + pad];
  }

  double _step(double range) {
    final raw = range / 6;
    final p = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    for (final m in [1.0, 2.0, 5.0, 10.0]) {
      if (m * p >= raw) return m * p;
    }
    return 10 * p;
  }

  TextPainter _tp(String t, Color c, double sz, FontWeight w) => TextPainter(
      text: TextSpan(
          text: t,
          style: TextStyle(color: c, fontSize: sz, fontWeight: w)),
      textDirection: TextDirection.ltr)
    ..layout();

  // align: 0 centre, -1 right-aligned to o.dx, 1 left-aligned from o.dx
  void _text(Canvas c, String t, Offset o,
      {int align = 0,
      Color color = const Color(0xFF6B6B80),
      double size = 10.5,
      FontWeight w = FontWeight.w500}) {
    final tp = _tp(t, color, size, w);
    final dx = align == 0 ? -tp.width / 2 : (align < 0 ? -tp.width : 0.0);
    tp.paint(c, Offset(o.dx + dx, o.dy));
  }

  void _dash(Canvas c, Offset a, Offset b, Paint p) {
    final d = (b - a).distance;
    if (d < 1) return;
    final dir = (b - a) / d;
    const on = 6.0, off = 5.0;
    var s = 0.0;
    while (s < d) {
      final e = math.min(s + on, d);
      c.drawLine(a + dir * s, a + dir * e, p);
      s += on + off;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final pts = _list('points');
    final fns = _list('functions');
    final segs = _list('lines');

    var xmin = _num(spec['xmin'], double.nan);
    var xmax = _num(spec['xmax'], double.nan);
    var ymin = _num(spec['ymin'], double.nan);
    var ymax = _num(spec['ymax'], double.nan);
    if (xmin.isNaN || xmax.isNaN || xmin >= xmax) {
      final v = <double>[0];
      for (final p in pts) {
        v.add(_num(p['x'], 0));
      }
      for (final s in segs) {
        v.add(_num(s['x1'], 0));
        v.add(_num(s['x2'], 0));
      }
      final r = _auto(v);
      xmin = r[0];
      xmax = r[1];
    }
    if (ymin.isNaN || ymax.isNaN || ymin >= ymax) {
      final v = <double>[0];
      for (final p in pts) {
        v.add(_num(p['y'], 0));
      }
      for (final s in segs) {
        v.add(_num(s['y1'], 0));
        v.add(_num(s['y2'], 0));
      }
      final r = _auto(v);
      ymin = r[0];
      ymax = r[1];
    }

    const l = 38.0, r = 14.0, t = 10.0, b = 26.0;
    final w = size.width - l - r;
    final h = size.height - t - b;
    if (w <= 0 || h <= 0) return;
    double px(double x) => l + (x - xmin) / (xmax - xmin) * w;
    double py(double y) => t + h - (y - ymin) / (ymax - ymin) * h;

    // grid + tick labels
    final grid = Paint()
      ..color = const Color(0xFFEDE9F6)
      ..strokeWidth = 1;
    final sx = _step(xmax - xmin);
    final sy = _step(ymax - ymin);
    for (var k = (xmin / sx).ceil(); k * sx <= xmax + 1e-9; k++) {
      final gx = k * sx;
      canvas.drawLine(Offset(px(gx), t), Offset(px(gx), t + h), grid);
      _text(canvas, _fmt(gx), Offset(px(gx), t + h + 5));
    }
    for (var k = (ymin / sy).ceil(); k * sy <= ymax + 1e-9; k++) {
      final gy = k * sy;
      canvas.drawLine(Offset(l, py(gy)), Offset(l + w, py(gy)), grid);
      _text(canvas, _fmt(gy), Offset(l - 6, py(gy) - 7), align: -1);
    }
    canvas.drawRect(
        Rect.fromLTWH(l, t, w, h),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xFFD9D2EA)
          ..strokeWidth = 1);

    // axes
    final axis = Paint()
      ..color = const Color(0xFF3A3A4C)
      ..strokeWidth = 1.7;
    if (ymin <= 0 && ymax >= 0) {
      canvas.drawLine(Offset(l, py(0)), Offset(l + w, py(0)), axis);
    }
    if (xmin <= 0 && xmax >= 0) {
      canvas.drawLine(Offset(px(0), t), Offset(px(0), t + h), axis);
    }
    final xl = (spec['xlabel'] ?? '').toString();
    final yl = (spec['ylabel'] ?? '').toString();
    if (xl.isNotEmpty) {
      _text(canvas, xl, Offset(l + w - 4, t + h - 18),
          align: -1, color: _ink, size: 12, w: FontWeight.w700);
    }
    if (yl.isNotEmpty) {
      _text(canvas, yl, Offset(l + 5, t + 3),
          align: 1, color: _ink, size: 12, w: FontWeight.w700);
    }

    // curves and segments (clipped to the plot)
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(l, t, w, h));
    var ci = 0;
    for (final f in fns) {
      final color = _zaPalette[ci++ % _zaPalette.length];
      final src = (f['expr'] ?? '').toString();
      if (src.trim().isEmpty) continue;
      try {
        final ex = _Expr(src.contains('=') ? src.split('=').last : src);
        final path = Path();
        var pen = false;
        double? prev;
        const n = 400;
        for (var k = 0; k <= n; k++) {
          final x = xmin + (xmax - xmin) * k / n;
          final y = ex.eval(x);
          if (y.isNaN || y.isInfinite || y.abs() > 1e6) {
            pen = false;
            prev = null;
            continue;
          }
          if (prev != null && (y - prev).abs() > (ymax - ymin) * 1.5) {
            pen = false;
          }
          if (!pen) {
            path.moveTo(px(x), py(y));
          } else {
            path.lineTo(px(x), py(y));
          }
          pen = true;
          prev = y;
        }
        canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = color
              ..strokeWidth = 2.8
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round
              ..isAntiAlias = true);
      } catch (_) {}
    }
    for (final sg in segs) {
      final a = Offset(px(_num(sg['x1'], 0)), py(_num(sg['y1'], 0)));
      final e = Offset(px(_num(sg['x2'], 0)), py(_num(sg['y2'], 0)));
      final dashed = sg['dashed'] == true;
      final color =
          dashed ? const Color(0xFF8E8EA8) : _zaPalette[ci++ % _zaPalette.length];
      final p = Paint()
        ..color = color
        ..strokeWidth = dashed ? 1.7 : 2.8
        ..strokeCap = StrokeCap.round;
      if (dashed) {
        _dash(canvas, a, e, p);
      } else {
        canvas.drawLine(a, e, p);
      }
    }
    canvas.restore();

    // points
    for (final p in pts) {
      final x = _num(p['x'], double.nan);
      final y = _num(p['y'], double.nan);
      if (x.isNaN || y.isNaN) continue;
      final o = Offset(px(x), py(y));
      canvas.drawCircle(o, 7, Paint()..color = Colors.white);
      canvas.drawCircle(o, 5, Paint()..color = const Color(0xFFEF4444));
      final lab = (p['label'] ?? '').toString();
      if (lab.isNotEmpty) {
        final tp = _tp(lab, _ink, 12, FontWeight.w800);
        var dx = o.dx + 9;
        if (dx + tp.width > size.width - 2) dx = o.dx - 9 - tp.width;
        final dy = math.max(0.0, o.dy - 22);
        tp.paint(canvas, Offset(dx, dy));
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

// ---------- quiz ----------
class ZaQuiz extends StatefulWidget {
  final Map<String, dynamic> spec;
  const ZaQuiz({super.key, required this.spec});
  @override
  State<ZaQuiz> createState() => _ZaQuizState();
}

class _ZaQuizState extends State<ZaQuiz> {
  late List<Map<String, dynamic>> qs;
  late List<int?> picked;
  bool awarded = false;
  String xpMsg = '';

  @override
  void initState() {
    super.initState();
    final raw = widget.spec['questions'];
    qs = (raw is List ? raw : const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where(
            (e) => e['options'] is List && (e['options'] as List).length >= 2)
        .toList();
    picked = List<int?>.filled(qs.length, null);
  }

  Future<void> _maybeAward() async {
    if (awarded || picked.any((p) => p == null)) return;
    awarded = true;
    var score = 0;
    for (var i = 0; i < qs.length; i++) {
      if (picked[i] == _ans(qs[i])) score++;
    }
    try {
      final dynamic d = await Api.post(
          '/api/zaxp.php', {'score': score, 'total': qs.length});
      if (!mounted) return;
      if (d is Map) {
        final g = (d['gained'] is num) ? (d['gained'] as num).toInt() : 0;
        final left = (d['left'] is num) ? (d['left'] as num).toInt() : 0;
        setState(() {
          xpMsg = g > 0
              ? '+\$g XP added to your League score'
              : (left == 0 && d['ok'] == true
                  ? 'Daily quiz XP limit reached. Come back tomorrow!'
                  : '');
        });
      }
    } catch (_) {}
  }

  int _ans(Map<String, dynamic> q) {
    final opts = (q['options'] as List).map((e) => e.toString()).toList();
    final a = q['answer'];
    if (a is num) {
      final k = a.toInt();
      return (k >= 0 && k < opts.length) ? k : 0;
    }
    final t = a?.toString().trim() ?? '';
    final asInt = int.tryParse(t);
    if (asInt != null && asInt >= 0 && asInt < opts.length) return asInt;
    if (t.length == 1) {
      final k = t.toUpperCase().codeUnitAt(0) - 65;
      if (k >= 0 && k < opts.length) return k;
    }
    final k = opts.indexWhere((o) => o.trim().toLowerCase() == t.toLowerCase());
    return k >= 0 ? k : 0;
  }

  @override
  Widget build(BuildContext context) {
    if (qs.isEmpty) return const SizedBox.shrink();
    final title = (widget.spec['title'] ?? 'Quiz').toString();
    final done = picked.every((p) => p != null);
    var score = 0;
    for (var i = 0; i < qs.length; i++) {
      if (picked[i] == _ans(qs[i])) score++;
    }
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
          color: const Color(0xFFFAF8FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE3DAF5))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.quiz_rounded, color: ZTheme.accent.value),
          const SizedBox(width: 8),
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800, color: _ink))),
        ]),
        const SizedBox(height: 2),
        Text('${qs.length} questions · tap the answer you think is correct',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B6B80))),
        for (var i = 0; i < qs.length; i++) _question(i),
        if (done) _result(score),
      ]),
    );
  }

  Widget _question(int i) {
    final q = qs[i];
    final opts = (q['options'] as List).map((e) => e.toString()).toList();
    final ans = _ans(q);
    final sel = picked[i];
    final why = (q['why'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GptMarkdown('**${i + 1}.** ${q['q'] ?? ''}',
            style: const TextStyle(
                fontSize: 16, fontWeight: FontWeight.w600, height: 1.45)),
        const SizedBox(height: 8),
        for (var k = 0; k < opts.length; k++) _option(i, k, opts[k], ans, sel),
        if (sel != null && why.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: const Color(0xFFF1EBFB),
                borderRadius: BorderRadius.circular(10)),
            child: GptMarkdown('**Why:** $why',
                style: const TextStyle(fontSize: 14, height: 1.45)),
          ),
      ]),
    );
  }

  Widget _option(int i, int k, String text, int ans, int? sel) {
    var bg = Colors.white;
    var bd = const Color(0xFFD9D2EA);
    IconData? ic;
    Color? icc;
    if (sel != null) {
      if (k == ans) {
        bg = const Color(0xFFE6F7EE);
        bd = const Color(0xFF2E9E5B);
        ic = Icons.check_circle_rounded;
        icc = const Color(0xFF2E9E5B);
      } else if (k == sel) {
        bg = const Color(0xFFFDE8E8);
        bd = const Color(0xFFE05555);
        ic = Icons.cancel_rounded;
        icc = const Color(0xFFE05555);
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: bd, width: 1.4)),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: sel != null
              ? null
              : () {
                  setState(() => picked[i] = k);
                  _maybeAward();
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(children: [
              Text('${String.fromCharCode(65 + k)}.',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: ZTheme.accent.value)),
              const SizedBox(width: 10),
              Expanded(
                  child: GptMarkdown(text,
                      style: const TextStyle(fontSize: 15, height: 1.35))),
              if (ic != null) Icon(ic, color: icc, size: 22),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _result(int score) {
    final n = qs.length;
    final pct = score / n;
    final msg = pct >= 0.8
        ? 'Excellent work!'
        : pct >= 0.5
            ? 'Good effort. Review the red ones.'
            : 'Keep practising, you can do it!';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: const Color(0xFFF1EBFB),
          borderRadius: BorderRadius.circular(14)),
      child: Column(children: [
        Text('Score: $score / $n',
            style: const TextStyle(
                fontSize: 22, fontWeight: FontWeight.w900, color: _ink)),
        const SizedBox(height: 4),
        Text(msg, style: const TextStyle(fontSize: 14.5)),
        if (xpMsg.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(xpMsg,
                  style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2E9E5B)))),
        TextButton.icon(
          onPressed: () =>
              setState(() => picked = List<int?>.filled(qs.length, null)),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Try again'),
        ),
      ]),
    );
  }
}

class ZaFlashcards extends StatefulWidget {
  final Map<String, dynamic> spec;
  const ZaFlashcards({super.key, required this.spec});
  @override
  State<ZaFlashcards> createState() => _ZaFlashcardsState();
}

class _ZaFlashcardsState extends State<ZaFlashcards> {
  late List<Map<String, dynamic>> cards;
  int idx = 0;
  bool flipped = false;

  @override
  void initState() {
    super.initState();
    final raw = widget.spec['cards'];
    cards = (raw is List ? raw : const [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) => (e['front'] ?? '').toString().isNotEmpty)
        .toList();
  }

  void _go(int d) => setState(() {
        idx = (idx + d).clamp(0, cards.length - 1);
        flipped = false;
      });

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox.shrink();
    final c = cards[idx];
    final title = (widget.spec['title'] ?? 'Flashcards').toString();
    final text = (flipped ? c['back'] : c['front'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
          color: const Color(0xFFFAF8FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE3DAF5))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.style_rounded, color: ZTheme.accent.value),
          const SizedBox(width: 8),
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800, color: _ink))),
        ]),
        const SizedBox(height: 2),
        Text('Card ${idx + 1} of ${cards.length} · tap the card to flip',
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B6B80))),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => setState(() => flipped = !flipped),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: Container(
              key: ValueKey('$idx-$flipped'),
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 170),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: flipped ? const Color(0xFFF1EBFB) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: flipped
                          ? ZTheme.accent.value
                          : const Color(0xFFD9D2EA),
                      width: 1.6)),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(flipped ? 'ANSWER' : 'QUESTION',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                            color: ZTheme.accent.value)),
                    const SizedBox(height: 10),
                    GptMarkdown(text,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            height: 1.4,
                            color: _ink)),
                  ]),
            ),
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          IconButton(
              onPressed: idx > 0 ? () => _go(-1) : null,
              icon: const Icon(Icons.chevron_left_rounded, size: 30)),
          TextButton.icon(
              onPressed: () => setState(() {
                    cards.shuffle(math.Random());
                    idx = 0;
                    flipped = false;
                  }),
              icon: const Icon(Icons.shuffle_rounded, size: 18),
              label: const Text('Shuffle')),
          IconButton(
              onPressed: idx < cards.length - 1 ? () => _go(1) : null,
              icon: const Icon(Icons.chevron_right_rounded, size: 30)),
        ]),
      ]),
    );
  }
}
