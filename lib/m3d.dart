import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

const String _m3dBase = 'https://zingapp.alwaysdata.net/m3d.php';
final RegExp _m3dMark = RegExp(r'<!--m3d:([a-z0-9_-]+)-->');

/// Full screen interactive 3D model (rotate with a finger, pinch to zoom).
class Model3dScreen extends StatefulWidget {
  final String model, title;
  const Model3dScreen({super.key, required this.model, this.title = ''});
  @override
  State<Model3dScreen> createState() => _Model3dState();
}

class _Model3dState extends State<Model3dScreen> {
  late final WebViewController _wc;
  int _p = 0;
  @override
  void initState() {
    super.initState();
    final u = Uri.parse(_m3dBase).replace(queryParameters: {
      'm': widget.model,
      if (widget.title.isNotEmpty) 't': widget.title,
    });
    _wc = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFFFFFFF))
      ..setNavigationDelegate(NavigationDelegate(onProgress: (p) {
        if (mounted) setState(() => _p = p);
      }))
      ..loadRequest(u);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFFFFFFF),
        appBar: AppBar(
          backgroundColor: const Color(0xFF6CB4E8),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: const Text('3D', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
        body: Stack(children: [
          WebViewWidget(controller: _wc),
          if (_p < 100)
            LinearProgressIndicator(
                value: _p / 100,
                minHeight: 3,
                color: const Color(0xFFFF8A3D),
                backgroundColor: Colors.transparent),
        ]),
      );
}

/// Small "3D" button that opens the viewer.
class M3dChip extends StatelessWidget {
  final String model, title;
  const M3dChip({super.key, required this.model, this.title = ''});
  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF0B79C7),
        borderRadius: BorderRadius.circular(18),
        elevation: 3,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => Model3dScreen(model: model, title: title))),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.view_in_ar_rounded, color: Colors.white, size: 18),
              SizedBox(width: 5),
              Text('3D',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 14)),
            ]),
          ),
        ),
      );
}

/// Picha yenye 3D (kama TIE): 3D inapakia papo hapo ndani ya picha, na kuna vitufe vya zoom / rudi kwenye picha / zungusha.
class M3dFigure extends StatefulWidget {
  final String model;
  final Widget child;
  const M3dFigure({super.key, required this.model, required this.child});
  @override
  State<M3dFigure> createState() => _M3dFigureState();
}

class _M3dFigureState extends State<M3dFigure> {
  static const Color _blue = Color(0xFF4DA3E8);
  final GlobalKey _k = GlobalKey();
  WebViewController? _wc;
  bool _on = false;
  double _h = 300;
  int _p = 0;

  static int _auto = 0;
  bool _counted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_on && _auto < 0) {
        _auto++;
        _counted = true;
        _open3d();
      }
    });
  }

  @override
  void dispose() {
    if (_counted) _auto--;
    super.dispose();
  }

  void _open3d() {
    final sz = _k.currentContext?.size;
    if (sz != null) _h = sz.height.clamp(260.0, 460.0).toDouble();
    if (_wc == null) {
      final c = WebViewController();
      c.setJavaScriptMode(JavaScriptMode.unrestricted);
      c.setBackgroundColor(const Color(0xFFFFFFFF));
      c.setNavigationDelegate(NavigationDelegate(onProgress: (p) {
        if (mounted) setState(() => _p = p);
      }, onPageFinished: (_) {
        c.runJavaScript("var s=document.createElement('style');s.textContent='#ti,#hi,#bt,#wm{display:none!important}';document.head.appendChild(s)");
      }));
      c.loadRequest(Uri.parse('$_m3dBase?m=${Uri.encodeQueryComponent(widget.model)}&embed=1'));
      _wc = c;
    }
    setState(() => _on = true);
  }

  void _rotate() {
    _wc?.runJavaScript("(window.f3dRot||function(){var a=document.getElementById('ar');if(a)a.click()})()");
  }

  void _zoom() {
    if (_on) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => Model3dScreen(model: widget.model)));
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(
        builder: (c) => Scaffold(
              backgroundColor: Colors.white,
              body: SafeArea(
                  child: Stack(children: [
                Positioned.fill(child: InteractiveViewer(minScale: 1, maxScale: 6, child: Center(child: widget.child))),
                Positioned(top: 8, right: 8, child: _sq(Icons.close_rounded, () => Navigator.of(c).pop())),
              ])),
            )));
  }

  Widget _sq(IconData ic, VoidCallback onTap) => Material(
        color: _blue,
        elevation: 3,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox(width: 46, height: 46, child: Icon(ic, color: Colors.white, size: 28))),
      );

  @override
  Widget build(BuildContext context) {
    final body = _on
        ? SizedBox(
            height: _h,
            width: double.infinity,
            child: Stack(children: [
              Positioned.fill(
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: WebViewWidget(
                          controller: _wc!,
                          gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer())}))),
              if (_p < 100)
                const Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    child: LinearProgressIndicator(minHeight: 3, color: _blue, backgroundColor: Colors.transparent)),
            ]))
        : KeyedSubtree(key: _k, child: widget.child);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Stack(children: [
        body,
        Positioned(top: 8, right: 8, child: _sq(Icons.zoom_in_rounded, _zoom)),
        if (!_on)
          Positioned(
              right: 8,
              bottom: 8,
              child: Material(
                  color: _blue,
                  elevation: 3,
                  shape: const CircleBorder(),
                  child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _open3d,
                      child: const SizedBox(
                          width: 48, height: 48, child: Icon(Icons.view_in_ar_rounded, color: Colors.white, size: 30))))),
      ]),
      if (_on)
        Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _sq(Icons.photo_library_outlined, () => setState(() => _on = false)),
              GestureDetector(
                  onTap: _rotate,
                  child: const Icon(Icons.threed_rotation_rounded, size: 46, color: _blue)),
            ])),
    ]);
  }
}

// ---------- Utambuzi wa kiotomatiki: jina la kifaa lolote ndani ya SVG -> modeli sahihi ----------
const Map<String, List<String>> _m3dAlias = {
  'beaker': ['beaker', 'glass beaker', 'bika'],
  'bunsen-burner': ['bunsen burner', 'bunsen', 'burner', 'kichomea'],
  'conical-flask': ['conical flask', 'erlenmeyer', 'erlenmeyer flask', 'chupa ya konika'],
  'round-flask': ['round bottom flask', 'round bottomed flask', 'round flask', 'boiling flask', 'chupa ya duara'],
  'test-tube': ['test tube', 'boiling tube', 'mrija wa majaribio', 'mrija'],
  'measuring-cylinder': ['measuring cylinder', 'graduated cylinder', 'silinda ya kupimia'],
  'funnel': ['funnel', 'filter funnel', 'funeli'],
  'petri-dish': ['petri dish', 'petri', 'sahani ya petri'],
  'dropper': ['dropper', 'dropping pipette', 'kitone'],
  'tripod-gauze': ['tripod stand', 'tripod', 'wire gauze', 'gauze'],
  'spirit-lamp': ['spirit lamp', 'alcohol lamp', 'taa ya spiriti'],
  'retort-stand': ['retort stand', 'clamp stand', 'stendi ya retort'],
  'test-tube-rack': ['test tube rack', 'rafu ya mirija'],
  'voltmeter': ['voltmeter', 'volt meter', 'voltimita'],
  'burette': ['burette', 'buret', 'bureti'],
  'volumetric-flask': ['volumetric flask', 'standard flask', 'chupa ya volumetric'],
  'evaporating-dish': ['evaporating dish', 'evaporating basin', 'sahani ya kuvukiza'],
  'crucible': ['crucible', 'kikombe cha kuyeyusha'],
  'mortar-pestle': ['mortar and pestle', 'mortar', 'pestle', 'kinu', 'mchi'],
  'thermometer': ['thermometer', 'kipimajoto'],
  'reagent-bottle': ['reagent bottle', 'chupa ya kemikali'],
  'separating-funnel': ['separating funnel', 'funeli ya kutenganisha'],
  'condenser': ['liebig condenser', 'condenser', 'kondensa'],
  'balance': ['electronic balance', 'top pan balance', 'beam balance', 'weighing balance', 'weighing scale', 'mizani'],
  'microscope': ['microscope', 'darubini'],
  'battery': ['battery', 'dry cell', 'betri'],
  'magnet': ['horseshoe magnet', 'bar magnet', 'magnet', 'sumaku'],
  'wash-bottle': ['wash bottle', 'squeeze bottle'],
  'watch-glass': ['watch glass', 'kioo cha saa'],
  'pipette': ['volumetric pipette', 'pipette', 'pipeti'],
  'stopwatch': ['stopwatch', 'stop watch', 'saa ya kuhesabu'],
  'light-bulb': ['light bulb', 'bulb', 'balbu'],
  'gas-jar': ['gas jar', 'gas collecting jar', 'jar'],
  'spatula': ['spatula', 'spatura'],
  'convex-lens': ['convex lens', 'converging lens', 'lens', 'lenzi'],
  'glass-prism': ['glass prism', 'optical prism', 'triangular glass prism'],
  'u-tube': ['u tube', 'u shaped tube', 'manometer'],
};
// modeli za zamani za three.js (m3d.php): zinatambuliwa kwa majina mahususi tu

Future<List<Map<String, dynamic>>>? _m3dList;
Future<List<Map<String, dynamic>>> _m3dModels() {
  return _m3dList ??= () async {
    try {
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final rq = await c.getUrl(Uri.parse('https://zingapp.alwaysdata.net/data/models.json'));
      final rs = await rq.close();
      final body = await rs.transform(utf8.decoder).join();
      c.close();
      final j = jsonDecode(body);
      if (j is List) return j.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {}
    _m3dList = null;
    return <Map<String, dynamic>>[];
  }();
}

String _m3dNorm(String s) => s.toLowerCase().replaceAll(RegExp(r'[_\-]+'), ' ').replaceAll(RegExp(r'\s+'), ' ');

/// Inarudisha id ya modeli inayolingana zaidi na maandishi/majina yaliyomo kwenye [text], au null.
Future<String?> m3dDetect(String text) async {
  var t = ' ${_m3dNorm(text)} ';
  // maandishi ya kioevu (ml, water, meniscus...) yakitaja 'cylinder' ni measuring cylinder, si umbo la hesabu
  if (RegExp(r'(^|[^a-z0-9])(ml|millilitres?|meniscus|liquids?|water)([^a-z0-9]|$)').hasMatch(t)) {
    t = t.replaceAllMapped(RegExp(r'(measuring )?cylinder'), (m) => m[1] == null ? 'measuring cylinder' : m[0]!);
  }
  final ms = await _m3dModels();
  final cand = <String, List<String>>{};
  // maumbo ya zamani yameondolewa: 3D inatoka kwenye shelf (models.json) tu
  for (final m in ms) {
    final id = m['id'];
    if (id is! String) continue;
    final l = <String>[...?_m3dAlias[id], _m3dNorm(id)];
    final nm = m['name'];
    if (nm is String) l.add(_m3dNorm(nm));
    cand[id] = l;
  }
  String? best;
  var bl = 0;
  cand.forEach((id, al) {
    for (final a0 in al) {
      final a = a0.trim();
      if (a.length < 3 || a.length <= bl) continue;
      final re = RegExp('(^|[^a-z0-9])' + a.split(' ').map(RegExp.escape).join(' ?') + r'(s|es)?([^a-z0-9]|$)');
      if (re.hasMatch(t)) {
        best = id;
        bl = a.length;
      }
    }
  });
  return best;
}

class _M3dAuto extends StatefulWidget {
  final String svg;
  final Widget child;
  final String? fallback;
  final String hint;
  const _M3dAuto({required this.svg, required this.child, this.fallback, this.hint = ''});
  @override
  State<_M3dAuto> createState() => _M3dAutoState();
}

class _M3dAutoState extends State<_M3dAuto> {
  String? _id;
  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void didUpdateWidget(covariant _M3dAuto old) {
    super.didUpdateWidget(old);
    if (old.svg != widget.svg) {
      _id = null;
      _find();
    }
  }

  Future<void> _find() async {
    final s = widget.svg;
    final id = await m3dDetect('$s ${widget.hint}') ?? widget.fallback;
    if (mounted && s == widget.svg && id != null) setState(() => _id = id);
  }

  @override
  Widget build(BuildContext context) => _id == null ? widget.child : M3dFigure(model: _id!, child: widget.child);
}

/// Inaweka 3D ndani ya picha: kifaa kinatambuliwa kutoka majina ndani ya SVG (na [hint] = maandishi ya karibu).
/// Alama <!--m3d:id--> ni mbadala tu kama hakuna kifaa cha kabati kinachotambuliwa. <!--m3d:none--> inazuia 3D.
final RegExp _animMark = RegExp(r'<!--anim:(https?://[^\s<>"]+?)-->');

/// Animation (GIF/WebP) zilizowekwa kwenye SVG kwa alama <!--anim:URL--> zinaonyeshwa chini ya picha.
Widget _animBelow(String svg, Widget w) {
  final urls = _animMark.allMatches(svg).map((e) => e.group(1)!).toList();
  if (urls.isEmpty) return w;
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
    w,
    for (final u in urls)
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(u,
              fit: BoxFit.contain,
              gaplessPlayback: true,
              loadingBuilder: (c, ch, pr) => pr == null
                  ? ch
                  : const SizedBox(height: 140, child: Center(child: CircularProgressIndicator())),
              errorBuilder: (c, e, st) => const SizedBox.shrink()),
        ),
      ),
  ]);
}

Widget m3dWrap(String svg, Widget child, {String hint = ''}) => _animBelow(svg, _m3dWrap0(svg, child, hint: hint));

Widget _m3dWrap0(String svg, Widget child, {String hint = ''}) {
  final m = _m3dMark.firstMatch(svg);
  if (m != null && m.group(1) == 'none') return child;
  if (m != null) return M3dFigure(model: m.group(1)!, child: child);
  return _M3dAuto(svg: svg, child: child, fallback: null, hint: hint);
}

/// Sawa na [m3dWrap] lakini kwa ufunguo "m3d" unaotumwa na server.
Widget m3dFor(dynamic key, Widget child) {
  if (key is! String || key.isEmpty || key == 'none') return child;
  return M3dFigure(model: key, child: child);
}
