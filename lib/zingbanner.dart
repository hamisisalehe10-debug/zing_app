import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const Color _ink = Color(0xFF101F35);

TextStyle _b(double size, {double ls = 0}) => GoogleFonts.poppins(
    fontSize: size,
    fontWeight: FontWeight.w900,
    letterSpacing: ls,
    color: _ink);

class ZingBanner extends StatefulWidget {
  const ZingBanner({super.key});
  @override
  State<ZingBanner> createState() => _ZingBannerState();
}

class _ZingBannerState extends State<ZingBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat();

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const letters = ['Z', 'I', 'N', 'G'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 56),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('THE GOVERNMENT AND REPUBLIC OF TANZANIA',
                style: _b(10, ls: .6))),
        AnimatedBuilder(
            animation: c,
            builder: (_, __) => Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < letters.length; i++)
                    Transform.translate(
                        offset: Offset(
                            0,
                            -8 *
                                math.max(
                                    0.0,
                                    math.sin(
                                        2 * math.pi * (c.value - i * 0.12)))),
                        child: Text(letters[i], style: _b(34, ls: 3))),
                ])),
        FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('HaSwa Digital Online School', style: _b(12))),
      ]),
    );
  }
}
