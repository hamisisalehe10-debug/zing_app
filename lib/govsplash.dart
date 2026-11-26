import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'gate.dart';

class GovSplash extends StatefulWidget {
  const GovSplash({super.key});
  @override
  State<GovSplash> createState() => _GovSplashState();
}

class _GovSplashState extends State<GovSplash> {
  Timer? _t;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(milliseconds: 1800), _next);
  }

  void _next() {
    if (_gone || !mounted) return;
    _gone = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => const Gate(),
    ));
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.of(context).size.width * 0.7).clamp(0.0, 320.0).toDouble();
    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _next,
        child: SafeArea(
          child: Stack(children: [
            Center(
              child: SvgPicture.asset('assets/brand/haswa_icon.svg', width: w),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 24,
              child: Text('\u00a9 ${DateTime.now().year} HaSwa Digital',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      fontSize: 12, color: const Color(0xFF8A97A6))),
            ),
          ]),
        ),
      ),
    );
  }
}
