import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TieNote extends StatefulWidget {
  final String url;
  const TieNote({super.key, required this.url});
  @override
  State<TieNote> createState() => _TieNoteState();
}

class _TieNoteState extends State<TieNote> {
  static const _bg = Color(0xFFFBFCFE);
  late final WebViewController _c;
  double _h = 300;
  double _pending = 0;
  bool _ready = false;
  bool _failed = false;
  Timer? _deb;
  Timer? _tmo;

  void _apply() {
    if (!mounted) return;
    if (!_ready || (_pending - _h).abs() > 6) {
      setState(() {
        _h = _pending;
        _ready = true;
        _failed = false;
      });
    }
  }

  void _load() {
    _tmo?.cancel();
    _tmo = Timer(const Duration(seconds: 12), () {
      if (mounted && !_ready) setState(() => _failed = true);
    });
    _c.loadRequest(Uri.parse('${widget.url}&e=1'));
  }

  @override
  void initState() {
    super.initState();
    final base = widget.url.split('?').first;
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_bg)
      ..addJavaScriptChannel('H', onMessageReceived: (m) {
        final v = double.tryParse(m.message) ?? 0;
        if (!mounted || v < 50) return;
        _pending = v;
        if (!_ready) {
          _apply();
          return;
        }
        _deb?.cancel();
        _deb = Timer(const Duration(milliseconds: 150), _apply);
      })
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (_) => _c.runJavaScript(
            "(function(){document.documentElement.style.overflow='hidden';"
            "document.body.style.overflow='hidden';"
            "var n=document.querySelector('.notes');if(!n)return;"
            "function p(){H.postMessage(String(n.getBoundingClientRect().height+24))}"
            "p();new ResizeObserver(p).observe(n);})()"),
        onWebResourceError: (e) {
          if (mounted && !_ready && e.isForMainFrame == true) {
            setState(() => _failed = true);
          }
        },
        onNavigationRequest: (r) =>
            r.url.startsWith(base) || r.url == 'about:blank'
                ? NavigationDecision.navigate
                : NavigationDecision.prevent,
      ));
    _load();
  }

  @override
  void dispose() {
    _deb?.cancel();
    _tmo?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _h,
        child: Stack(children: [
          IgnorePointer(child: WebViewWidget(controller: _c)),
          if (!_ready)
            Positioned.fill(
                child: Container(
                    color: _bg,
                    child: Center(
                        child: _failed
                            ? TextButton(
                                onPressed: () {
                                  setState(() => _failed = false);
                                  _load();
                                },
                                child: const Text('Jaribu tena / Retry'))
                            : const CircularProgressIndicator(
                                color: Color(0xFF56ADE8))))),
        ]),
      );
}
