import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'api.dart';

// ---------------------------------------------------------------------------
// ZingVideo: put it anywhere in a lesson page. It asks the server whether this
// lesson has a video (only the FIRST lesson of a unit does) and shows nothing
// if not. The video link is never shown on screen and there is no download
// button or long-press menu. The player frame is the phone's own video player.
// ---------------------------------------------------------------------------

class ZingVideo extends StatefulWidget {
  final String lessonId;
  const ZingVideo({super.key, required this.lessonId});
  @override
  State<ZingVideo> createState() => _ZingVideoState();
}

class _ZingVideoState extends State<ZingVideo> {
  WebViewController? _c;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _html(String u) {
    final src = const HtmlEscape(HtmlEscapeMode.attribute).convert(u);
    return '''<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">
<style>
html,body{margin:0;padding:0;height:100%;background:#fff;overflow:hidden}
video{display:block;width:100%;height:100%;object-fit:contain;background:#000;border-radius:22px;outline:none}
</style></head><body>
<video id="v" src="$src#t=0.1" controls playsinline preload="metadata" controlsList="nodownload noplaybackrate noremoteplayback" disablePictureInPicture disableRemotePlayback></video>
<script>
document.addEventListener('contextmenu',function(e){e.preventDefault();});
document.addEventListener('dragstart',function(e){e.preventDefault();});
</script></body></html>''';
  }

  Future<void> _load() async {
    try {
      final r = await Api.get(
          '/api/video.php?lesson=${Uri.encodeComponent(widget.lessonId)}');
      final u = (r['url'] ?? '').toString();
      if (!mounted || r['ok'] != true || !u.startsWith('https://')) return;
      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.white)
        ..setNavigationDelegate(NavigationDelegate(
          onNavigationRequest: (req) {
            final x = req.url;
            return (x.startsWith('data:') || x.startsWith('about:'))
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
        ));
      final p = c.platform;
      if (p is AndroidWebViewController) {
        p.setCustomWidgetCallbacks(
          onShowCustomWidget: (widget, callback) {
            SystemChrome.setPreferredOrientations([
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]);
            SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
            Navigator.of(context).push(MaterialPageRoute<void>(
              fullscreenDialog: true,
              builder: (_) => PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, result) {
                  if (!didPop) callback();
                },
                child: Scaffold(backgroundColor: Colors.black, body: widget),
              ),
            ));
          },
          onHideCustomWidget: () {
            SystemChrome.setPreferredOrientations(
                [DeviceOrientation.portraitUp]);
            SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
            if (mounted) Navigator.of(context).pop();
          },
        );
      }
      await c.loadHtmlString(_html(u));
      if (!mounted) return;
      setState(() => _c = c);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: WebViewWidget(controller: c),
      ),
    );
  }
}
