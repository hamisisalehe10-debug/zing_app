import 'stats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

const kEm = Color(0xFF08C49A);
const kEmd = Color(0xFF06A07D);
const kLine = Color(0xFFE5E5E5);
const kInk = Color(0xFF101F35);

TextStyle zt(double size,
        {FontWeight w = FontWeight.w800, Color c = kInk, double? h}) =>
    GoogleFonts.poppins(fontSize: size, fontWeight: w, color: c, height: h);

class Raised extends StatelessWidget {
  final Widget child;
  final Color color, edge;
  final Color? outline;
  final double depth, radius;
  final VoidCallback? onTap;
  const Raised(
      {super.key,
      required this.child,
      required this.color,
      required this.edge,
      this.outline,
      this.depth = 4,
      this.radius = 16,
      this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: EdgeInsets.only(bottom: depth),
          decoration: BoxDecoration(
              color: edge, borderRadius: BorderRadius.circular(radius)),
          child: Container(
            decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(radius),
                border:
                    outline == null ? null : Border.all(color: outline!, width: 2)),
            child: child,
          ),
        ),
      );
}

class ZBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final String kind;
  final bool small;
  const ZBtn(this.label,
      {super.key, this.onTap, this.kind = 'primary', this.small = false});
  @override
  Widget build(BuildContext context) {
    Color bg, fg, edge;
    Color? outline;
    switch (kind) {
      case 'ghost':
        bg = Colors.white;
        fg = kEmd;
        edge = kLine;
        outline = kLine;
        break;
      case 'light':
        bg = Colors.white;
        fg = kEmd;
        edge = const Color(0xFFCFEEE6);
        break;
      default:
        bg = ZTheme.accent.value;
        fg = Colors.white;
        edge = kEmd;
    }
    return Opacity(
      opacity: onTap == null ? .6 : 1,
      child: Raised(
        color: bg,
        edge: edge,
        outline: outline,
        depth: 5,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
              vertical: small ? 12 : 16, horizontal: small ? 18 : 0),
          child: Center(
            widthFactor: small ? 1 : null,
            heightFactor: 1,
            child: Text(label,
                textAlign: TextAlign.center,
                style: zt(small ? 14 : 17, w: FontWeight.w900, c: fg)),
          ),
        ),
      ),
    );
  }
}

class Clock extends StatefulWidget {
  final Widget Function(BuildContext, double) builder;
  const Clock({super.key, required this.builder});
  @override
  State<Clock> createState() => _ClockState();
}

class _ClockState extends State<Clock> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(seconds: 1000))
    ..repeat();
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _c, builder: (ctx, _) => widget.builder(ctx, _c.value * 1000));
}

Widget subjectIcon(String svg) => SizedBox(
      height: 52,
      child: Center(
        child: svg.isEmpty
            ? const SizedBox()
            : SvgPicture.string(svg,
                height: 44, errorBuilder: (c, e, s) => const SizedBox()),
      ),
    );

Widget errBox(String t) => Container(
      margin: const EdgeInsets.symmetric(vertical: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
          color: const Color(0xFFFFE3E3),
          border: Border.all(color: const Color(0xFFFFB8B8), width: 2),
          borderRadius: BorderRadius.circular(14)),
      child: Text(t,
          style: zt(15, w: FontWeight.w600, c: const Color(0xFF8A1C1C), h: 1.4)),
    );
