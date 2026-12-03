import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'widgets.dart';

class ZingWord extends StatelessWidget {
  final double size;
  const ZingWord({super.key, this.size = 58});
  @override
  Widget build(BuildContext context) {
    const cols = [
      Color(0xFF08C49A),
      Color(0xFFFFB400),
      Color(0xFFFF6B3D),
      Color(0xFF3D9BFF),
    ];
    const ch = ['z', 'i', 'n', 'g'];
    return Clock(
      builder: (c, t) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 4; i++)
            Transform.translate(
              offset: Offset(0, -5 * math.max(0.0, math.sin(t * 2.4 - i * .7))),
              child: Text(
                ch[i],
                style: GoogleFonts.poppins(
                    fontSize: size,
                    fontWeight: FontWeight.w900,
                    height: 1,
                    letterSpacing: -1,
                    color: cols[i]),
              ),
            ),
        ],
      ),
    );
  }
}
