import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';

final _mre = RegExp(
    r'\$\$([\s\S]+?)\$\$|\\\[([\s\S]+?)\\\]|\\\(([\s\S]+?)\\\)|\$([^\s$](?:[^$\n]*?[^\s$])?)\$');

List<InlineSpan> mathSpans(String text, TextStyle style) {
  if (!text.contains(r'$') && !text.contains(r'\(') && !text.contains(r'\[')) {
    return [TextSpan(text: text, style: style)];
  }
  final out = <InlineSpan>[];
  var last = 0;
  for (final m in _mre.allMatches(text)) {
    if (m.start > last) out.add(TextSpan(text: text.substring(last, m.start), style: style));
    final tex = (m.group(1) ?? m.group(2) ?? m.group(3) ?? m.group(4) ?? '').trim();
    final display = m.group(1) != null || m.group(2) != null;
    final raw = m.group(0)!;
    out.add(WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: Math.tex(
        tex,
        textStyle: style,
        mathStyle: display ? MathStyle.display : MathStyle.text,
        onErrorFallback: (e) => Text(raw, style: style),
      ),
    ));
    last = m.end;
  }
  if (last < text.length) out.add(TextSpan(text: text.substring(last), style: style));
  return out;
}

class MathText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TextAlign? align;
  const MathText(this.text, {super.key, required this.style, this.align});
  @override
  Widget build(BuildContext context) =>
      Text.rich(TextSpan(children: mathSpans(text, style)), textAlign: align);
}
