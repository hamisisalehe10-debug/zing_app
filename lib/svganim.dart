import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:path_drawing/path_drawing.dart';
import 'package:xml/xml.dart';
import 'widgets.dart';

const _skip = <String>{
  'defs', 'clipPath', 'mask', 'linearGradient', 'radialGradient', 'filter',
  'style', 'title', 'desc', 'metadata', 'symbol', 'pattern', 'marker'
};
const _shapes = <String>{
  'path', 'rect', 'circle', 'ellipse', 'line', 'polygon', 'polyline'
};

List<double> _nums(String s) =>
    RegExp(r'-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?')
        .allMatches(s)
        .map((m) => double.parse(m.group(0)!))
        .toList();

double _num(String s) {
  final m = RegExp(r'^-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?')
      .firstMatch(s.trim());
  return m == null ? 0.0 : (double.tryParse(m.group(0)!) ?? 0.0);
}

double _fr(String? s, double d) {
  if (s == null) return d;
  final v = _num(s);
  return s.trim().endsWith('%') ? v / 100 : v;
}

double _secs(String s) {
  final v = _num(s);
  return s.trim().endsWith('ms') ? v / 1000 : v;
}

int? _argb(String raw) {
  final s = raw.trim().toLowerCase();
  if (s.isEmpty || s == 'none' || s == 'transparent') return null;
  if (s.startsWith('#')) {
    var h = s.substring(1);
    if (h.length == 3) h = h.split('').map((x) => '$x$x').join();
    if (h.length == 6) {
      h = 'ff$h';
    } else if (h.length == 8) {
      h = h.substring(6) + h.substring(0, 6);
    }
    return int.tryParse(h, radix: 16);
  }
  if (s.startsWith('rgb')) {
    final n = _nums(s);
    if (n.length < 3) return null;
    final al = n.length > 3 ? n[3] : 1.0;
    return ((al * 255).round() << 24) |
        (n[0].round() << 16) |
        (n[1].round() << 8) |
        n[2].round();
  }
  const named = <String, int>{
    'white': 0xFFFFFFFF,
    'black': 0xFF000000,
    'red': 0xFFFF0000,
    'blue': 0xFF0000FF,
    'green': 0xFF008000,
    'yellow': 0xFFFFFF00,
    'orange': 0xFFFFA500,
    'gray': 0xFF808080,
    'grey': 0xFF808080,
  };
  return named[s];
}

Color _mk(int argb, double op) {
  final a = ((((argb >> 24) & 0xFF) * op).round().clamp(0, 255)).toInt();
  return Color((a << 24) | (argb & 0xFFFFFF));
}

StrokeCap _cap(String? s) => s == 'round'
    ? StrokeCap.round
    : s == 'square'
        ? StrokeCap.square
        : StrokeCap.butt;

StrokeJoin _join(String? s) => s == 'round'
    ? StrokeJoin.round
    : s == 'bevel'
        ? StrokeJoin.bevel
        : StrokeJoin.miter;

Matrix4 _mat6(List<double> n) {
  final m = Matrix4.identity();
  m.storage[0] = n[0];
  m.storage[1] = n[1];
  m.storage[4] = n[2];
  m.storage[5] = n[3];
  m.storage[12] = n[4];
  m.storage[13] = n[5];
  return m;
}

Matrix4? _tf(String? s) {
  if (s == null || s.trim().isEmpty) return null;
  final m = Matrix4.identity();
  for (final f in RegExp(r'(\w+)\s*\(([^)]*)\)').allMatches(s)) {
    final n = _nums(f.group(2)!);
    switch (f.group(1)) {
      case 'translate':
        {
          m.translate(n.isNotEmpty ? n[0] : 0.0, n.length > 1 ? n[1] : 0.0);
          break;
        }
      case 'scale':
        {
          final sx = n.isNotEmpty ? n[0] : 1.0;
          m.scale(sx, n.length > 1 ? n[1] : sx, 1.0);
          break;
        }
      case 'rotate':
        {
          if (n.length == 3) m.translate(n[1], n[2]);
          m.rotateZ((n.isNotEmpty ? n[0] : 0.0) * math.pi / 180);
          if (n.length == 3) m.translate(-n[1], -n[2]);
          break;
        }
      case 'matrix':
        {
          if (n.length == 6) m.multiply(_mat6(n));
          break;
        }
      case 'skewX':
        {
          if (n.isNotEmpty) m.multiply(Matrix4.skewX(n[0] * math.pi / 180));
          break;
        }
      case 'skewY':
        {
          if (n.isNotEmpty) m.multiply(Matrix4.skewY(n[0] * math.pi / 180));
          break;
        }
    }
  }
  return m;
}

// ---------- CSS animations from cartoons.css / people.css ----------

class _K {
  final double at, tx, ty, rot, sx, sy, op;
  const _K(this.at,
      {this.tx = 0, this.ty = 0, this.rot = 0, this.sx = 1, this.sy = 1, this.op = 1});
}

class _Val {
  final double tx, ty, rot, sx, sy, op;
  const _Val(this.tx, this.ty, this.rot, this.sx, this.sy, this.op);
}

class _Spec {
  final double dur, delay;
  final bool alt, rev;
  final Curve curve;
  final List<_K> k;
  final String pivot;
  _Spec(this.dur, this.k,
      {this.delay = 0,
      this.alt = false,
      this.rev = false,
      this.curve = Curves.easeInOut,
      this.pivot = 'o'});
  _Spec _c({double? dur, double? delay, bool? rev, String? pivot}) => _Spec(
      dur ?? this.dur, k,
      delay: delay ?? this.delay,
      alt: alt,
      rev: rev ?? this.rev,
      curve: curve,
      pivot: pivot ?? this.pivot);
  _Spec rv() => _c(rev: !rev);
  _Spec pv(String p) => _c(pivot: p);
  _Spec dl(double d) => _c(delay: d);
  _Spec du(double d) => _c(dur: d);
}

final _swA = _Spec(.55, [_K(0, rot: -38), _K(1, rot: 38)], alt: true);
final _swB = _Spec(.55, [_K(0, rot: 38), _K(1, rot: -38)], alt: true);
final _bob = _Spec(.275, [_K(0), _K(1, ty: -6)], alt: true, pivot: 'n');
final _cd = _Spec(1.8, [_K(0), _K(1, ty: -5)], alt: true, pivot: 'n');
final _tilt = _Spec(3, [_K(0, rot: -3), _K(1, rot: 3)], alt: true, pivot: 't');
final _bulb = _Spec(1.6, [_K(0), _K(1, sx: 1.14, sy: 1.14)], alt: true, pivot: 'c');
final _rays = _Spec(1.6, [_K(0, op: .25), _K(1)], alt: true, pivot: 'n');
final _sym = _Spec(3, [_K(0), _K(1, ty: -12)], alt: true, pivot: 'n');
final _wv = _Spec(1, [_K(0, rot: -8), _K(1, rot: 8)], alt: true);
final _bb = _Spec(2, [_K(0), _K(1, ty: -30, op: 0)], curve: Curves.easeIn, pivot: 'n');
final _eb = _Spec(4, [_K(0), _K(.92), _K(.95, sy: .1), _K(1)], curve: Curves.ease, pivot: 'c');
final _blink = _Spec(4.6, [_K(0), _K(.92), _K(.95, sy: .08), _K(1)], curve: Curves.ease, pivot: 'c');
final _pbob = _Spec(3, [_K(0), _K(.5, ty: -2.5), _K(1)], pivot: 'n');
final _wave = _Spec(1.2, [_K(0, rot: -8), _K(.5, rot: 14), _K(1, rot: -8)], pivot: 'bl');
final _talk = _Spec(.26, [_K(0, sy: .45), _K(1, sy: 1.25)], alt: true, pivot: 'tc');
final _fly = _Spec(8, [_K(0, tx: -40), _K(1, tx: 420, ty: -26)], curve: Curves.linear, pivot: 'n');
final _drift = _Spec(30, [_K(0), _K(1, tx: 40)], alt: true, curve: Curves.linear, pivot: 'n');
final _grow = _Spec(5, [_K(0, sx: .78, sy: .78), _K(1, sx: 1.04, sy: 1.04)], alt: true, pivot: 'bc');
final _drip = _Spec(1.1, [_K(0, op: 0), _K(.2, tx: 2.8, ty: 8, op: 1), _K(1, tx: 14, ty: 40, op: 0)], curve: Curves.linear, pivot: 'n');
final _glow = _Spec(2, [_K(0, op: .3), _K(1, op: .9)], alt: true, pivot: 'n');
final _jumpy = _Spec(.5, [_K(0), _K(1, ty: -12)], alt: true, pivot: 'n');

_Spec? _specFor(Set<String> c, Set<String> anc) {
  if (c.isEmpty) return null;
  if (c.contains('lg')) {
    if (c.contains('a')) return _swA;
    if (c.contains('b')) return _swA.rv();
    return null;
  }
  if (c.contains('arm')) {
    if (c.contains('a')) return _swB.pv('bl');
    if (c.contains('b')) return _swB.rv().pv('bl');
    return _wave;
  }
  if (c.contains('tilt')) return _tilt;
  if (c.contains('wv')) return _wv;
  if (c.contains('bob')) return _bob;
  if (c.contains('cd')) return c.contains('d2') ? _cd.dl(.6) : _cd;
  if (c.contains('bulb')) return _bulb;
  if (c.contains('rays')) return _rays;
  if (c.contains('sym')) {
    return c.contains('s3')
        ? _sym.dl(1.6)
        : c.contains('s2')
            ? _sym.dl(.8)
            : _sym;
  }
  if (c.contains('bb')) {
    return c.contains('b3')
        ? _bb.dl(1.2)
        : c.contains('b2')
            ? _bb.dl(.6)
            : _bb;
  }
  if (c.contains('ey')) return _eb;
  if (c.contains('eyes')) return _blink;
  if (c.contains('mouth')) return anc.contains('talk') ? _talk : null;
  if (c.contains('pr')) return anc.contains('jump') ? _jumpy : _pbob;
  if (c.contains('bd')) {
    return c.contains('bd2')
        ? _fly.du(11).dl(-4)
        : c.contains('bd3')
            ? _fly.du(9).dl(-7)
            : _fly;
  }
  if (c.contains('cl')) return _drift;
  if (c.contains('plant')) return _grow;
  if (c.contains('dr')) {
    return c.contains('dr3')
        ? _drip.dl(-.8)
        : c.contains('dr2')
            ? _drip.dl(-.4)
            : _drip;
  }
  if (c.contains('glow')) return _glow;
  return null;
}

_Val? _eval(_Spec s, double t) {
  final tt = t - s.delay;
  if (tt < 0) return null;
  final it = tt / s.dur;
  final i = it.floor();
  final fr = it - i;
  var p = fr;
  if (s.alt && (s.rev ? i.isEven : i.isOdd)) p = 1 - fr;
  final k = s.k;
  var a = k.first;
  var b = k.last;
  for (var j = 0; j < k.length - 1; j++) {
    if (p <= k[j + 1].at) {
      a = k[j];
      b = k[j + 1];
      break;
    }
  }
  final span = b.at - a.at;
  final f = span <= 0
      ? 1.0
      : s.curve.transform(((p - a.at) / span).clamp(0.0, 1.0).toDouble());
  double l(double x, double y) => x + (y - x) * f;
  return _Val(l(a.tx, b.tx), l(a.ty, b.ty), l(a.rot, b.rot), l(a.sx, b.sx),
      l(a.sy, b.sy), l(a.op, b.op));
}

// ---------- SVG document ----------

class _St {
  final String fill, stroke;
  final double sw, fo, so, blur;
  final StrokeCap cap;
  final StrokeJoin join;
  const _St(
      {this.fill = '#000000',
      this.stroke = 'none',
      this.sw = 1,
      this.fo = 1,
      this.so = 1,
      this.blur = 0,
      this.cap = StrokeCap.butt,
      this.join = StrokeJoin.miter});
  _St merge(Map<String, String> a, SvgDoc d) {
    var b = blur;
    final f = a['filter'];
    if (f != null && f.startsWith('url(')) b = d.blurOf(f);
    return _St(
      fill: a['fill'] ?? fill,
      stroke: a['stroke'] ?? stroke,
      sw: a['stroke-width'] != null ? _num(a['stroke-width']!) : sw,
      fo: a['fill-opacity'] != null ? _num(a['fill-opacity']!) : fo,
      so: a['stroke-opacity'] != null ? _num(a['stroke-opacity']!) : so,
      blur: b,
      cap: a['stroke-linecap'] != null ? _cap(a['stroke-linecap']) : cap,
      join: a['stroke-linejoin'] != null ? _join(a['stroke-linejoin']) : join,
    );
  }
}

class SvgDoc {
  final XmlElement root;
  final Rect viewBox;
  final Map<String, XmlElement> ids = {};
  final Map<XmlElement, Map<String, String>> _attrs = {};
  final Map<XmlElement, Set<String>> _cls = {};
  final Map<XmlElement, Path> _paths = {};
  final Map<XmlElement, Rect> _bb = {};
  final Map<String, Path> _clips = {};
  SvgDoc._(this.root, this.viewBox);

  static SvgDoc parse(String s) {
    final root = XmlDocument.parse(s).rootElement;
    Rect vb;
    final v = root.getAttribute('viewBox');
    final n = v == null ? <double>[] : _nums(v);
    if (n.length == 4 && n[2] > 0 && n[3] > 0) {
      vb = Rect.fromLTWH(n[0], n[1], n[2], n[3]);
    } else {
      final w = _num(root.getAttribute('width') ?? '300');
      final h = _num(root.getAttribute('height') ?? '300');
      vb = Rect.fromLTWH(0, 0, w > 0 ? w : 300, h > 0 ? h : 300);
    }
    final d = SvgDoc._(root, vb);
    for (final e in root.descendantElements) {
      final id = e.getAttribute('id');
      if (id != null) d.ids[id] = e;
    }
    return d;
  }

  Map<String, String> _a(XmlElement e) => _attrs.putIfAbsent(e, () {
        final m = <String, String>{};
        for (final at in e.attributes) {
          m[at.name.qualified] = at.value;
          m.putIfAbsent(at.name.local, () => at.value);
        }
        final st = m['style'];
        if (st != null) {
          for (final part in st.split(';')) {
            final i = part.indexOf(':');
            if (i > 0) {
              m[part.substring(0, i).trim()] = part.substring(i + 1).trim();
            }
          }
        }
        return m;
      });

  Set<String> _cl(XmlElement e) => _cls.putIfAbsent(
      e,
      () => (_a(e)['class'] ?? '')
          .split(RegExp(r'\s+'))
          .where((x) => x.isNotEmpty)
          .toSet());

  double blurOf(String ref) {
    final id = RegExp(r'#([^)\s]+)').firstMatch(ref)?.group(1);
    final f = id == null ? null : ids[id];
    if (f == null) return 0;
    for (final k in f.descendantElements) {
      if (k.name.local == 'feGaussianBlur') {
        return _num(_a(k)['stdDeviation'] ?? '0');
      }
    }
    return 0;
  }

  Path _path(XmlElement e) => _paths.putIfAbsent(e, () {
        final a = _a(e);
        final nm = e.name.local;
        var p = Path();
        try {
          if (nm == 'path') {
            p = parseSvgPathData(a['d'] ?? '');
          } else if (nm == 'rect') {
            final x = _num(a['x'] ?? '0');
            final y = _num(a['y'] ?? '0');
            final w = _num(a['width'] ?? '0');
            final h = _num(a['height'] ?? '0');
            var rx = a['rx'] != null ? _num(a['rx']!) : -1.0;
            var ry = a['ry'] != null ? _num(a['ry']!) : -1.0;
            if (rx < 0 && ry < 0) {
              rx = 0;
              ry = 0;
            } else if (rx < 0) {
              rx = ry;
            } else if (ry < 0) {
              ry = rx;
            }
            if (rx > 0 || ry > 0) {
              p.addRRect(RRect.fromRectXY(Rect.fromLTWH(x, y, w, h), rx, ry));
            } else {
              p.addRect(Rect.fromLTWH(x, y, w, h));
            }
          } else if (nm == 'circle') {
            p.addOval(Rect.fromCircle(
                center: Offset(_num(a['cx'] ?? '0'), _num(a['cy'] ?? '0')),
                radius: _num(a['r'] ?? '0')));
          } else if (nm == 'ellipse') {
            p.addOval(Rect.fromCenter(
                center: Offset(_num(a['cx'] ?? '0'), _num(a['cy'] ?? '0')),
                width: _num(a['rx'] ?? '0') * 2,
                height: _num(a['ry'] ?? '0') * 2));
          } else if (nm == 'line') {
            p.moveTo(_num(a['x1'] ?? '0'), _num(a['y1'] ?? '0'));
            p.lineTo(_num(a['x2'] ?? '0'), _num(a['y2'] ?? '0'));
          } else if (nm == 'polygon' || nm == 'polyline') {
            final n = _nums(a['points'] ?? '');
            for (var i = 0; i + 1 < n.length; i += 2) {
              if (i == 0) {
                p.moveTo(n[0], n[1]);
              } else {
                p.lineTo(n[i], n[i + 1]);
              }
            }
            if (nm == 'polygon') p.close();
          }
        } catch (_) {
          p = Path();
        }
        return p;
      });

  Rect? _bbox(XmlElement e) {
    final c = _bb[e];
    if (c != null) return c;
    Rect? r;
    final n = e.name.local;
    if (_shapes.contains(n)) {
      r = _path(e).getBounds();
    } else if (n == 'g' || n == 'a' || n == 'svg') {
      for (final k in e.childElements) {
        if (_skip.contains(k.name.local)) continue;
        final cb = _bbox(k);
        if (cb == null) continue;
        final t = _tf(_a(k)['transform']);
        final tb = t == null ? cb : MatrixUtils.transformRect(t, cb);
        r = r == null ? tb : r.expandToInclude(tb);
      }
    }
    if (r != null) _bb[e] = r;
    return r;
  }

  Offset _pivot(XmlElement e, String k) {
    if (k == 'o' || k == 'n') return Offset.zero;
    if (k == 't') return const Offset(0, -32);
    final b = _bbox(e) ?? Rect.zero;
    switch (k) {
      case 'c':
        return b.center;
      case 'bl':
        return b.bottomLeft;
      case 'bc':
        return b.bottomCenter;
      case 'tc':
        return b.topCenter;
    }
    return Offset.zero;
  }

  Path? _clip(String ref) {
    final id = RegExp(r'#([^)\s]+)').firstMatch(ref)?.group(1);
    final el = id == null ? null : ids[id];
    if (id == null || el == null) return null;
    return _clips.putIfAbsent(id, () {
      final out = Path();
      for (final k in el.childElements) {
        if (!_shapes.contains(k.name.local)) continue;
        var p = _path(k);
        final tm = _tf(_a(k)['transform']);
        if (tm != null) p = p.transform(tm.storage);
        out.addPath(p, Offset.zero);
      }
      return out;
    });
  }

  Shader? _grad(String ref, Rect b, double op) {
    final id = RegExp(r'#([^)\s]+)').firstMatch(ref)?.group(1);
    final g = id == null ? null : ids[id];
    if (g == null) return null;
    final ga = _a(g);
    var sg = g;
    var guard = 0;
    while (!sg.childElements.any((x) => x.name.local == 'stop') && guard++ < 4) {
      final h = _a(sg)['href'];
      final nx = h == null ? null : ids[h.replaceFirst('#', '')];
      if (nx == null) break;
      sg = nx;
    }
    final colors = <Color>[];
    final stops = <double>[];
    for (final s in sg.childElements.where((x) => x.name.local == 'stop')) {
      final sa = _a(s);
      final c = _argb(sa['stop-color'] ?? '#000000') ?? 0x00000000;
      final so = sa['stop-opacity'] == null ? 1.0 : _num(sa['stop-opacity']!);
      colors.add(_mk(c, so * op));
      stops.add(_fr(sa['offset'], 0).clamp(0.0, 1.0).toDouble());
    }
    if (colors.isEmpty) return null;
    if (colors.length == 1) {
      colors.add(colors.first);
      stops.add(1.0);
    }
    final u = ga['gradientUnits'] == 'userSpaceOnUse';
    if (g.name.local == 'linearGradient') {
      final x1 = _fr(ga['x1'], 0), y1 = _fr(ga['y1'], 0);
      final x2 = _fr(ga['x2'], 1), y2 = _fr(ga['y2'], 0);
      final p1 = u ? Offset(x1, y1) : Offset(b.left + x1 * b.width, b.top + y1 * b.height);
      final p2 = u ? Offset(x2, y2) : Offset(b.left + x2 * b.width, b.top + y2 * b.height);
      return ui.Gradient.linear(p1, p2, colors, stops);
    }
    final cx = _fr(ga['cx'], .5), cy = _fr(ga['cy'], .5), r = _fr(ga['r'], .5);
    if (u) return ui.Gradient.radial(Offset(cx, cy), r, colors, stops);
    if (b.width <= 0 || b.height <= 0) return null;
    final c = Offset(b.left + cx * b.width, b.top + cy * b.height);
    final m = Matrix4.identity()
      ..translate(c.dx, c.dy)
      ..scale(1.0, b.height / b.width, 1.0)
      ..translate(-c.dx, -c.dy);
    return ui.Gradient.radial(c, r * b.width, colors, stops, TileMode.clamp, m.storage);
  }

  void _shape(Canvas c, XmlElement e, Map<String, String> a, _St st) {
    final p = _path(e);
    final b = p.getBounds();
    if (a['fill-rule'] == 'evenodd') p.fillType = PathFillType.evenOdd;
    if (st.fill != 'none' && _shapes.contains(e.name.local) && e.name.local != 'line') {
      final paint = Paint()..isAntiAlias = true;
      var ok = true;
      if (st.fill.startsWith('url(')) {
        final sh = _grad(st.fill, b, st.fo);
        if (sh == null) {
          ok = false;
        } else {
          paint.shader = sh;
        }
      } else {
        final col = _argb(st.fill);
        if (col == null) {
          ok = false;
        } else {
          paint.color = _mk(col, st.fo);
        }
      }
      if (ok) {
        if (st.blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, st.blur);
        c.drawPath(p, paint);
      }
    }
    if (st.stroke != 'none') {
      final col = _argb(st.stroke);
      if (col != null && st.sw > 0) {
        final paint = Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.stroke
          ..strokeWidth = st.sw
          ..strokeCap = st.cap
          ..strokeJoin = st.join
          ..color = _mk(col, st.so);
        if (st.blur > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, st.blur);
        c.drawPath(p, paint);
      }
    }
  }

  void draw(Canvas c, double t) {
    final st = const _St().merge(_a(root), this);
    final anc = _cl(root);
    for (final k in root.childElements) {
      _node(c, k, st, anc, t, 0);
    }
  }

  void _node(Canvas c, XmlElement e, _St st, Set<String> anc, double t, int depth) {
    if (depth > 40) return;
    final n = e.name.local;
    if (_skip.contains(n)) return;
    final isG = n == 'g' || n == 'a' || n == 'svg' || n == 'switch';
    final isShape = _shapes.contains(n);
    if (!isG && !isShape && n != 'use') return;
    final a = _a(e);
    if (a['display'] == 'none') return;
    final cls = _cl(e);
    var spec = _specFor(cls, anc);
    if (spec != null) {
      final ad = a['animation-delay'];
      if (ad != null) spec = spec.dl(_secs(ad));
      final du = a['animation-duration'];
      if (du != null) {
        final dv = _secs(du);
        if (dv > 0) spec = spec.du(dv);
      }
    }
    final sp = spec;
    final v = sp == null ? null : _eval(sp, t);
    var op = a['opacity'] == null ? 1.0 : _num(a['opacity']!);
    if (v != null) op *= v.op;
    c.save();
    final tm = _tf(a['transform']);
    if (tm != null) c.transform(tm.storage);
    if (v != null && sp != null) {
      final pv = _pivot(e, sp.pivot);
      final m = Matrix4.identity()
        ..translate(pv.dx + v.tx, pv.dy + v.ty)
        ..rotateZ(v.rot * math.pi / 180)
        ..scale(v.sx, v.sy, 1.0)
        ..translate(-pv.dx, -pv.dy);
      c.transform(m.storage);
    }
    final cp = a['clip-path'];
    if (cp != null && cp.startsWith('url(')) {
      final cpath = _clip(cp);
      if (cpath != null) c.clipPath(cpath);
    }
    final layer = op < 0.999;
    if (layer) {
      c.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, op.clamp(0.0, 1.0).toDouble()));
    }
    final s2 = st.merge(a, this);
    if (n == 'use') {
      final h = a['href'];
      final ref = h == null ? null : ids[h.replaceFirst('#', '')];
      if (ref != null) {
        final x = _num(a['x'] ?? '0');
        final y = _num(a['y'] ?? '0');
        if (x != 0 || y != 0) c.translate(x, y);
        _node(c, ref, s2, anc, t, depth + 1);
      }
    } else if (isG) {
      final anc2 = cls.isEmpty ? anc : <String>{...anc, ...cls};
      for (final k in e.childElements) {
        _node(c, k, s2, anc2, t, depth + 1);
      }
    } else {
      _shape(c, e, a, s2);
    }
    if (layer) c.restore();
    c.restore();
  }
}

class AnimSvg extends StatefulWidget {
  final String? asset, svg;
  final double maxWidth;
  const AnimSvg({super.key, this.asset, this.svg, this.maxWidth = 320});
  @override
  State<AnimSvg> createState() => _AnimSvgState();
}

class _AnimSvgState extends State<AnimSvg> {
  static final Map<String, SvgDoc> _cache = {};
  SvgDoc? doc;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      SvgDoc? d;
      if (widget.asset != null) {
        d = _cache[widget.asset!];
        if (d == null) {
          d = SvgDoc.parse(await rootBundle.loadString(widget.asset!));
          _cache[widget.asset!] = d;
        }
      } else {
        d = SvgDoc.parse(widget.svg ?? '');
      }
      if (mounted) setState(() => doc = d);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return ConstrainedBox(
        constraints: BoxConstraints(maxWidth: widget.maxWidth),
        child: widget.asset != null
            ? SvgPicture.asset(widget.asset!)
            : SvgPicture.string(widget.svg ?? ''),
      );
    }
    final d = doc;
    if (d == null) return const SizedBox(height: 100);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: AspectRatio(
        aspectRatio: d.viewBox.width / d.viewBox.height,
        child: Clock(builder: (c, t) => CustomPaint(painter: _SvgPainter(d, t))),
      ),
    );
  }
}

class _SvgPainter extends CustomPainter {
  final SvgDoc d;
  final double t;
  _SvgPainter(this.d, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final vb = d.viewBox;
    canvas.save();
    canvas.scale(size.width / vb.width, size.height / vb.height);
    canvas.translate(-vb.left, -vb.top);
    d.draw(canvas, t);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
