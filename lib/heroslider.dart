import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class _S {
  final String img, title, sub;
  const _S(this.img, this.title, this.sub);
}

const int kSlideHoldMs = 4000;

const List<_S> _slides = [
  _S('https://ik.imagekit.io/ufntlgqjp/1791803583_Website---slider.jpg',
      'Elimu ya Sekondari', 'Zing: Jifunze popote, wakati wowote'),
  _S('https://ik.imagekit.io/ufntlgqjp/images%20(8).jpeg', 'KIDIGITALI',
      'Masomo yako kiganjani'),
  _S('https://ik.imagekit.io/ufntlgqjp/images%20(7).jpeg?updatedAt=1795125946720',
      'Kidato cha Kwanza hadi cha Nne', 'Masomo yote mahali pamoja'),
  _S('https://ik.imagekit.io/ufntlgqjp/images%20(9).jpeg?updatedAt=1795125946920',
      'UFANISI', 'Fanya mazoezi, pata matokeo bora'),
  _S('https://ik.imagekit.io/ufntlgqjp/images%20(10).jpeg?updatedAt=1795125946666',
      'Zing', 'Jifunze kwa furaha, ufaulu kwa uhakika'),
];

class HeroSlider extends StatefulWidget {
  const HeroSlider({super.key});
  @override
  State<HeroSlider> createState() => _HeroState();
}

class _HeroState extends State<HeroSlider> {
  final PageController _pc = PageController();
  int cur = 0;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    for (final s in _slides) {
      precacheImage(NetworkImage(s.img), context, onError: (e, st) {});
    }
  }

  void _start() {
    _t?.cancel();
    _t = Timer.periodic(const Duration(milliseconds: kSlideHoldMs), (_) => _go(cur + 1));
  }

  void _go(int i) {
    if (!_pc.hasClients) return;
    _pc.animateToPage(i % _slides.length,
        duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _t?.cancel();
    _pc.dispose();
    super.dispose();
  }

  Widget _arrow(IconData ic, VoidCallback f) => GestureDetector(
        onTap: () {
          f();
          _start();
        },
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
              color: Colors.white.withAlpha(70),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withAlpha(90), width: 1)),
          child: Icon(ic, color: Colors.white, size: 26),
        ),
      );

  Widget _slide(_S s) => Stack(fit: StackFit.expand, children: [
        Image.network(s.img,
            fit: BoxFit.cover,
            errorBuilder: (c, e, st) => Container(color: const Color(0xFF2B3A55))),
        Container(color: Colors.black.withAlpha(95)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 58),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(s.title,
                textAlign: TextAlign.center,
                style: GoogleFonts.greatVibes(
                    fontSize: 34,
                    color: Colors.white,
                    height: 1.1,
                    shadows: const [Shadow(color: Colors.black54, blurRadius: 6)])),
            const SizedBox(height: 10),
            Text('“${s.sub}”',
                textAlign: TextAlign.center,
                style: GoogleFonts.lato(
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    shadows: const [Shadow(color: Colors.black54, blurRadius: 4)])),
          ]),
        ),
      ]);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: AspectRatio(
          aspectRatio: 1.7,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Stack(children: [
              PageView.builder(
                controller: _pc,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => cur = i),
                itemBuilder: (c, i) => _slide(_slides[i]),
              ),
              Positioned(
                  left: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(
                      child: _arrow(Icons.chevron_left_rounded, () => _go(cur - 1)))),
              Positioned(
                  right: 8,
                  top: 0,
                  bottom: 0,
                  child: Center(
                      child: _arrow(Icons.chevron_right_rounded, () => _go(cur + 1)))),
              Positioned(
                left: 0,
                right: 0,
                bottom: 10,
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (int i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == cur ? 34 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                          color: i == cur
                              ? const Color(0xFF3DB2FF)
                              : Colors.white.withAlpha(110),
                          borderRadius: BorderRadius.circular(6)),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      );
}
