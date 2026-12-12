import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TieNote extends StatefulWidget {
  final String url;
  const TieNote({super.key, required this.url});
  @override
  State<TieNote> createState() => _TieNoteState();
}

class _TieNoteState extends State<TieNote> {
  late final WebViewController _c;
  double _h = 300;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final base = widget.url.split('?').first;
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel('H', onMessageReceived: (m) {
        final v = double.tryParse(m.message) ?? 0;
        if (!mounted || v < 50) return;
        if (!_ready || (v - _h).abs() > 3) {
          setState(() {
            _h = v;
            _ready = true;
          });
        }
      })
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => _c.runJavaScript(
            "(function(){var n=document.querySelector('.notes');if(!n)return;"
            "function p(){H.postMessage(String(n.getBoundingClientRect().height+24))}"
            "p();new ResizeObserver(p).observe(n);})()"),
        onNavigationRequest: (r) =>
            r.url.startsWith(base) || r.url == 'about:blank'
                ? NavigationDecision.navigate
                : NavigationDecision.prevent,
      ))
      ..loadRequest(Uri.parse('${widget.url}&e=1'));
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _h,
        child: Stack(children: [
          Opacity(
              opacity: _ready ? 1 : 0,
              child: IgnorePointer(child: WebViewWidget(controller: _c))),
          if (!_ready)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(color: Color(0xFF56ADE8)))),
        ]),
      );
}
