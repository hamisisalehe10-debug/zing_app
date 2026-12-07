import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

// Msingi wa server yako (HOS web). Badilisha ikiwa si sahihi.
const String kShelfBase = 'https://zingapp.alwaysdata.net';

class ShelfScreen extends StatefulWidget {
  final String? model; // mfano: 'beaker' -> inafungua kifaa kimoja
  const ShelfScreen({super.key, this.model});
  @override
  State<ShelfScreen> createState() => _ShelfScreenState();
}

class _ShelfScreenState extends State<ShelfScreen> {
  late final WebViewController _c;
  @override
  void initState() {
    super.initState();
    final q = widget.model == null ? '' : '?m=${Uri.encodeQueryComponent(widget.model!)}';
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse('$kShelfBase/shelf.php$q'));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Laboratory Instruments')),
        body: SafeArea(child: WebViewWidget(controller: _c)),
      );
}
