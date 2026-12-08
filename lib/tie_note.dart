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
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    final base = widget.url.split('?').first;
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) {
          if (mounted) setState(() => _ready = true);
        },
        onNavigationRequest: (r) =>
            r.url.startsWith(base) || r.url == 'about:blank'
                ? NavigationDecision.navigate
                : NavigationDecision.prevent,
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        WebViewWidget(controller: _c),
        if (!_ready)
          Positioned.fill(
              child: Container(
                  color: const Color(0xFFFBFCFE),
                  child: const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF56ADE8))))),
      ]);
}
