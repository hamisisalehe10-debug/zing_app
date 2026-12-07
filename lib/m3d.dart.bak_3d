import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

const String _m3dBase = 'https://zingapp.alwaysdata.net/m3d.php';
final RegExp _m3dMark = RegExp(r'<!--m3d:([a-z0-9_]+)-->');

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

/// Adds the 3D button on top of a figure when its svg carries a model marker.
Widget m3dWrap(String svg, Widget child) {
  final m = _m3dMark.firstMatch(svg);
  if (m == null) return child;
  return Stack(fit: StackFit.passthrough, children: [
    child,
    Positioned(right: 6, top: 6, child: M3dChip(model: m.group(1)!)),
  ]);
}

/// Same as [m3dWrap] but driven by the "m3d" key the server sends with a block.
Widget m3dFor(dynamic key, Widget child) {
  if (key is! String || key.isEmpty) return child;
  return Stack(fit: StackFit.passthrough, children: [
    child,
    Positioned(right: 6, top: 6, child: M3dChip(model: key)),
  ]);
}
