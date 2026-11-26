import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

const Color _b1 = Color(0xFF0B79C7);
const Color _b3 = Color(0xFF5EB0EA);
const Color _ink = Color(0xFF1B2A41);
const Color _soft = Color(0xFFE6EEF9);
const String _cdn = 'https://ik.imagekit.io/ufntlgqjp/';

TextStyle _p(double s, FontWeight w, Color c, {double ls = 0}) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c, letterSpacing: ls);

class _Sl {
  final String img, sw1, en1, sw2, en2;
  const _Sl(this.img, this.sw1, this.en1, this.sw2, this.en2);
}

const List<_Sl> _slides = [
  _Sl('${_cdn}1791803583_Website---slider.jpg', 'Elimu ya Sekondari',
      'Secondary Education', 'HaSwa: Jifunze popote, wakati wowote',
      'HaSwa: Learn anywhere, anytime'),
  _Sl('${_cdn}images%20(8).jpeg', 'KIDIGITALI', 'DIGITAL',
      'Masomo yako kiganjani', 'Your lessons in your pocket'),
  _Sl('${_cdn}images%20(7).jpeg?updatedAt=1795125946720',
      'Kidato cha Kwanza hadi cha Nne', 'Form One to Form Four',
      'Masomo yote mahali pamoja', 'All subjects in one place'),
  _Sl('${_cdn}images%20(9).jpeg?updatedAt=1795125946920', 'UFANISI', 'SUCCESS',
      'Fanya mazoezi, pata matokeo bora', 'Practice and get better results'),
  _Sl('${_cdn}images%20(10).jpeg?updatedAt=1795125946666', 'HaSwa', 'HaSwa',
      'Jifunze kwa furaha, ufaulu kwa uhakika',
      'Learn with joy, pass with confidence'),
];

class HaSwaLanding extends StatefulWidget {
  final VoidCallback onSignup, onLogin;
  const HaSwaLanding({super.key, required this.onSignup, required this.onLogin});
  @override
  State<HaSwaLanding> createState() => _HaSwaLandingState();
}

class _HaSwaLandingState extends State<HaSwaLanding>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 14))
        ..repeat();
  final PageController _pc = PageController(viewportFraction: .86);
  Timer? _t;
  int cur = 0;
  bool sw = true;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_pc.hasClients) return;
      _pc.animateToPage((cur + 1) % _slides.length,
          duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    _c.dispose();
    super.dispose();
  }

  String t(String s, String e) => sw ? s : e;

  Widget _circle(double s) => Container(
      width: s,
      height: s,
      decoration: const BoxDecoration(color: _soft, shape: BoxShape.circle));

  Widget _drop(int i) {
    final pr = (_c.value + i * .17) % 1.0;
    return Align(
      alignment: Alignment(-0.9 + i * 0.36, -1.4 + 2.8 * pr),
      child: Transform.rotate(
        angle: pr * 0.8,
        child: Icon(i.isEven ? Icons.edit_rounded : Icons.menu_book_rounded,
            size: 30, color: Colors.white30),
      ),
    );
  }

  Widget _hero() => ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Container(
          height: 200,
          decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [_b1, _b3])),
          child: Stack(children: [
            AnimatedBuilder(
                animation: _c,
                builder: (_, __) =>
                    Stack(children: [for (var i = 0; i < 6; i++) _drop(i)])),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 92,
                  height: 92,
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: SvgPicture.asset('assets/brand/haswa_icon.svg'),
                ),
                const SizedBox(height: 10),
                Text('HASWA DIGITAL ONLINE SCHOOL',
                    textAlign: TextAlign.center,
                    style: _p(18, FontWeight.w800, Colors.white, ls: .3)),
              ]),
            ),
          ]),
        ),
      );

  Widget _slide(_Sl s) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(fit: StackFit.expand, children: [
            Image.network(s.img,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Container(color: const Color(0xFFDFE8F3))),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 26, 14, 12),
                decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xC7081E3C)])),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(t(s.sw1, s.en1),
                          style: _p(16, FontWeight.w700, Colors.white)),
                      Text(t(s.sw2, s.en2),
                          style: _p(12.5, FontWeight.w400, Colors.white)),
                    ]),
              ),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFBFCFE),
      body: Stack(children: [
        Positioned(right: -190, top: 90, child: _circle(380)),
        Positioned(left: -150, top: mq.size.height * .46, child: _circle(300)),
        Positioned(right: -210, bottom: -120, child: _circle(420)),
        SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
                  children: [
                    _hero(),
                    const SizedBox(height: 22),
                    Text(t('KARIBU!', 'WELCOME!'),
                        textAlign: TextAlign.center,
                        style: _p(26, FontWeight.w800, _b1, ls: 3)),
                    const SizedBox(height: 2),
                    Text(t('SHULE MTANDAO YA HASWA', 'HASWA ONLINE SCHOOL'),
                        textAlign: TextAlign.center,
                        style: _p(19, FontWeight.w800, _ink)),
                    const SizedBox(height: 10),
                    Text(
                        t('Kupitia jukwaa hili utajifunza kwa masomo shirikishi, maswali ya mazoezi na msaidizi wa AI kwa ngazi ya sekondari. Chagua somo ili kuanza kujifunza.',
                            'On this platform you learn with interactive lessons, practice questions and an AI helper for secondary school. Choose a subject to start learning.'),
                        textAlign: TextAlign.center,
                        style: _p(15, FontWeight.w400, _ink).copyWith(height: 1.6)),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 210,
                      child: PageView.builder(
                          controller: _pc,
                          itemCount: _slides.length,
                          onPageChanged: (i) => setState(() => cur = i),
                          itemBuilder: (_, i) => _slide(_slides[i])),
                    ),
                    const SizedBox(height: 12),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      for (var i = 0; i < _slides.length; i++)
                        Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: i == cur ? _b1 : const Color(0xFFCFE3F6))),
                    ]),
                    const SizedBox(height: 18),
                    Row(children: [
                      Expanded(
                          child: ElevatedButton(
                              onPressed: widget.onSignup,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: _b1,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(56),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14))),
                              child: Text(t('Jisajili', 'Sign up'),
                                  style: _p(18, FontWeight.w700, Colors.white)))),
                      const SizedBox(width: 12),
                      Expanded(
                          child: OutlinedButton(
                              onPressed: widget.onLogin,
                              style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: _b1, width: 2),
                                  minimumSize: const Size.fromHeight(56),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14))),
                              child: Text(t('Ingia', 'Log in'),
                                  style: _p(18, FontWeight.w700, _b1)))),
                    ]),
                    const SizedBox(height: 28),
                    Text('\u00a9 ${DateTime.now().year} HaSwa Digital',
                        textAlign: TextAlign.center,
                        style: _p(12, FontWeight.w400, const Color(0xFF8A97A6))),
                  ]),
            ),
          ),
        ),
        Positioned(
          right: 14,
          bottom: 14 + mq.padding.bottom,
          child: PopupMenuButton<bool>(
            onSelected: (v) => setState(() => sw = v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: true, child: Text('\u{1F1F9}\u{1F1FF}  Kiswahili')),
              PopupMenuItem(value: false, child: Text('\u{1F1EC}\u{1F1E7}  English')),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(color: Color(0x29000000), blurRadius: 14)
                  ]),
              child: Text(sw ? '\u{1F1F9}\u{1F1FF} SW \u25BE' : '\u{1F1EC}\u{1F1E7} EN \u25BE',
                  style: _p(15, FontWeight.w600, _b1)),
            ),
          ),
        ),
      ]),
    );
  }
}
