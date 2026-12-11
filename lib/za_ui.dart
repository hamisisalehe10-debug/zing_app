import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _zaBlue = Color(0xFF0B7FD1);
const _zaInk = Color(0xFF1B2330);

/// Markdown nyepesi: ### vichwa, - orodha, 1. orodha, **nzito**, *italiki*, `code`
class ZaRichText extends StatelessWidget {
  final String text;
  final double size;
  const ZaRichText(this.text, {super.key, this.size = 16});

  static final _inline = RegExp(r'\*\*(.+?)\*\*|`([^`]+)`|\*(.+?)\*');

  List<InlineSpan> _spans(String s, TextStyle base) {
    final out = <InlineSpan>[];
    var i = 0;
    for (final m in _inline.allMatches(s)) {
      if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start)));
      if (m.group(1) != null) {
        out.add(TextSpan(text: m.group(1), style: const TextStyle(fontWeight: FontWeight.w700)));
      } else if (m.group(2) != null) {
        out.add(TextSpan(
            text: m.group(2),
            style: TextStyle(
                fontFamily: 'monospace', backgroundColor: const Color(0xFFEAF1F8), fontSize: base.fontSize! - 1.5)));
      } else {
        out.add(TextSpan(text: m.group(3), style: const TextStyle(fontStyle: FontStyle.italic)));
      }
      i = m.end;
    }
    if (i < s.length) out.add(TextSpan(text: s.substring(i)));
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final base = TextStyle(fontSize: size, height: 1.55, color: _zaInk);
    final kids = <Widget>[];
    for (final raw in text.split('\n')) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        kids.add(const SizedBox(height: 8));
        continue;
      }
      final h = RegExp(r'^(#{1,4})\s+(.*)$').firstMatch(line);
      final b = RegExp(r'^\s*[-*•]\s+(.*)$').firstMatch(line);
      final n = RegExp(r'^\s*(\d+)[.)]\s+(.*)$').firstMatch(line);
      if (h != null) {
        kids.add(Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 4),
            child: Text.rich(TextSpan(children: _spans(h.group(2)!, base)),
                style: base.copyWith(fontSize: size + 2, fontWeight: FontWeight.w700, color: _zaBlue))));
      } else if (b != null || n != null) {
        final lead = b != null ? '•' : '${n!.group(1)}.';
        final body = b != null ? b.group(1)! : n!.group(2)!;
        kids.add(Padding(
            padding: const EdgeInsets.only(left: 4, top: 3, bottom: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 24, child: Text(lead, style: base.copyWith(color: _zaBlue, fontWeight: FontWeight.w700))),
              Expanded(child: Text.rich(TextSpan(children: _spans(body, base)), style: base)),
            ])));
      } else {
        kids.add(Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Text.rich(TextSpan(children: _spans(line, base)), style: base)));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: kids);
  }
}

/// Inaonyesha jibu herufi kwa herufi (kama Gemini). Si streaming halisi ya seva.
class ZaTypewriter extends StatefulWidget {
  final String text;
  final bool animate;
  final VoidCallback? onDone;
  const ZaTypewriter({super.key, required this.text, this.animate = true, this.onDone});
  @override
  State<ZaTypewriter> createState() => _ZaTypewriterState();
}

class _ZaTypewriterState extends State<ZaTypewriter> {
  int _n = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    if (!widget.animate) {
      _n = widget.text.length;
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onDone?.call());
      return;
    }
    final step = widget.text.length > 600 ? 6 : 3;
    _t = Timer.periodic(const Duration(milliseconds: 16), (t) {
      if (!mounted) return;
      if (_n >= widget.text.length) {
        t.cancel();
        widget.onDone?.call();
        return;
      }
      setState(() => _n = (_n + step).clamp(0, widget.text.length));
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: () {
        if (_n < widget.text.length) setState(() => _n = widget.text.length);
      },
      child: ZaRichText(widget.text.substring(0, _n)));
}

/// Mstari wa picha/GIF unaosogea. Picha mbovu hujificha zenyewe.
class ZaImageStrip extends StatelessWidget {
  final List<Map<String, dynamic>> images;
  final void Function(Map<String, dynamic>) onTap;
  const ZaImageStrip({super.key, required this.images, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (images.isEmpty) return const SizedBox();
    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final m = images[i];
          final src = '${m['src'] ?? ''}';
          final w = ((m['w'] as num?) ?? 500).toDouble();
          final h = ((m['h'] as num?) ?? 375).toDouble();
          final width = (168 * (w / (h <= 0 ? 375 : h))).clamp(120.0, 300.0).toDouble();
          return GestureDetector(
            onTap: () => onTap(m),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: width,
                color: const Color(0xFFF0F4F8),
                child: Image.network(src,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    loadingBuilder: (c, child, p) => p == null
                        ? child
                        : const Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
                    errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.image_not_supported_outlined, color: Colors.black26))),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Kadi kamili ya jibu: maandishi, picha, vitufe, maswali ya kuendelea.
class ZaAnswerCard extends StatefulWidget {
  final String text;
  final List<Map<String, dynamic>> images;
  final List<String> followUps;
  final bool animate;
  final void Function(String) onAsk;
  final void Function(Map<String, dynamic>) onImage;
  final void Function(bool good)? onRate;
  const ZaAnswerCard(
      {super.key,
      required this.text,
      this.images = const [],
      this.followUps = const [],
      this.animate = true,
      required this.onAsk,
      required this.onImage,
      this.onRate});
  @override
  State<ZaAnswerCard> createState() => _ZaAnswerCardState();
}

class _ZaAnswerCardState extends State<ZaAnswerCard> {
  bool done = false;
  int rate = 0;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ZaTypewriter(text: widget.text, animate: widget.animate, onDone: () {
        if (mounted && !done) setState(() => done = true);
      }),
      if (done) ...[
        if (widget.images.isNotEmpty) ...[
          const SizedBox(height: 14),
          ZaImageStrip(images: widget.images, onTap: widget.onImage),
        ],
        const SizedBox(height: 8),
        Row(children: [
          IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy_rounded, size: 20),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: widget.text));
                ScaffoldMessenger.of(context)
                  ..clearSnackBars()
                  ..showSnackBar(const SnackBar(content: Text('Copied')));
              }),
          IconButton(
              icon: Icon(rate == 1 ? Icons.thumb_up_alt : Icons.thumb_up_alt_outlined, size: 20),
              onPressed: () {
                setState(() => rate = 1);
                widget.onRate?.call(true);
              }),
          IconButton(
              icon: Icon(rate == -1 ? Icons.thumb_down_alt : Icons.thumb_down_alt_outlined, size: 20),
              onPressed: () {
                setState(() => rate = -1);
                widget.onRate?.call(false);
              }),
        ]),
        if (widget.followUps.isNotEmpty)
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final f in widget.followUps.take(3))
              ActionChip(
                  backgroundColor: const Color(0xFFEAF3FC),
                  side: BorderSide.none,
                  label: Text(f, style: const TextStyle(color: _zaBlue, fontWeight: FontWeight.w600)),
                  onPressed: () => widget.onAsk(f)),
          ]),
      ],
    ]);
  }
}

class ZaReveal extends StatelessWidget {
  final Widget child;
  const ZaReveal({super.key, required this.child});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(opacity: v, child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: c)),
      child: child);
}
