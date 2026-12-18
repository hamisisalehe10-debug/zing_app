import 'dart:async';

import 'package:flutter/material.dart';

/// Writes a new answer out gradually, like Claude. Old answers and history
/// appear at once.
class ZaStream extends StatefulWidget {
  final String text;
  final Widget Function(String shown) builder;
  const ZaStream({super.key, required this.text, required this.builder});

  static DateTime _until = DateTime(2000);
  static final Set<int> _done = {};
  static void arm() => _until = DateTime.now().add(const Duration(seconds: 8));

  @override
  State<ZaStream> createState() => _ZaStreamState();
}

class _ZaStreamState extends State<ZaStream> {
  late int _n;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    final animate = DateTime.now().isBefore(ZaStream._until) &&
        !ZaStream._done.contains(widget.text.hashCode);
    _n = animate ? 0 : widget.text.length;
    if (animate) {
      final step = (widget.text.length / 110).ceil().clamp(2, 14);
      _t = Timer.periodic(const Duration(milliseconds: 22), (tm) {
        final len = widget.text.length;
        var n = _n + step;
        while (n < len && widget.text[n] != ' ') {
          n++;
        }
        if (n >= len) {
          n = len;
          tm.cancel();
          ZaStream._done.add(widget.text.hashCode);
        }
        if (mounted) setState(() => _n = n);
      });
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(widget.text.substring(0, _n.clamp(0, widget.text.length)));
}
