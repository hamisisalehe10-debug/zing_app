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
      ..setBackgroundColor(const Color(0xFF14375F))
      ..setNavigationDelegate(NavigationDelegate(onProgress: (p) {
        if (mounted) setState(() => _p = p);
      }))
      ..loadRequest(u);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF14375F),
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

  void _open3d() {
    final sz = _k.currentContext?.size;
    if (sz != null) _h = sz.height.clamp(260.0, 460.0).toDouble();
    if (_wc == null) {
      final c = WebViewController();
      c.setJavaScriptMode(JavaScriptMode.unrestricted);
      c.setBackgroundColor(const Color(0xFFEAF1F6));
      c.setNavigationDelegate(NavigationDelegate(onProgress: (p) {
        if (mounted) setState(() => _p = p);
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

/// Inaweka 3D ndani ya picha ikiwa svg ina alama <!--m3d:id-->.
Widget m3dWrap(String svg, Widget child) {
  final m = _m3dMark.firstMatch(svg);
  if (m == null) return child;
  return M3dFigure(model: m.group(1)!, child: child);
}

/// Sawa na [m3dWrap] lakini kwa ufunguo "m3d" unaotumwa na server.
Widget m3dFor(dynamic key, Widget child) {
  if (key is! String || key.isEmpty) return child;
  return M3dFigure(model: key, child: child);
}
