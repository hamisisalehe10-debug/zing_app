import 'ls_scale.dart';
import 'package:flutter/material.dart';

class ZCardDeck extends StatefulWidget {
  final List<Widget> cards;
  final Color accent;
  const ZCardDeck({super.key, required this.cards, required this.accent});
  @override
  State<ZCardDeck> createState() => _ZCardDeckState();
}

class _ZCardDeckState extends State<ZCardDeck>
    with SingleTickerProviderStateMixin {
  static const double _h = 270;
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 240));
  int _top = 0;
  double _dx = 0, _from = 0, _to = 0;
  bool _out = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      setState(() =>
          _dx = _from + (_to - _from) * Curves.easeOut.transform(_c.value));
    });
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && _out) {
        final n = widget.cards.length;
        setState(() {
          _top = n == 0 ? 0 : (_top + 1) % n;
          _dx = 0;
          _out = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _go(double to, bool out) {
    _from = _dx;
    _to = to;
    _out = out;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => LsScale(child: _lsBuild(context));
  Widget _lsBuild(BuildContext context) {
    final n = widget.cards.length;
    if (n == 0) return const SizedBox.shrink();
    final t = _top % n;
    final prog = (_dx.abs() / 140).clamp(0.0, 1.0);
    return Column(children: [
      LayoutBuilder(builder: (_, bc) {
        final w = bc.maxWidth;
        final behind = n > 3 ? 2 : n - 1;
        return SizedBox(
          height: _h + 22,
          child: Padding(
            padding: const EdgeInsets.only(top: 22, right: 22),
            child: Stack(clipBehavior: Clip.none, children: [
              for (var k = behind; k >= 1; k--)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: _h - 14,
                  child: Transform.translate(
                    offset: Offset(10.0 * (k - prog), -9.0 * (k - prog)),
                    child: Container(
                        decoration: BoxDecoration(
                            color: widget.accent.withAlpha(90 - 25 * k),
                            borderRadius: BorderRadius.circular(24))),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: _h,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (d) {
                    if (_c.isAnimating) return;
                    setState(() => _dx += d.delta.dx);
                  },
                  onHorizontalDragEnd: (d) {
                    if (_c.isAnimating) return;
                    final v = d.primaryVelocity ?? 0;
                    if (n > 1 && (_dx.abs() > 90 || v.abs() > 800)) {
                      final dir = _dx != 0 ? _dx.sign : v.sign;
                      _go(dir * w * 1.3, true);
                    } else {
                      _go(0, false);
                    }
                  },
                  child: Transform.translate(
                    offset: Offset(_dx, 0),
                    child: Transform.rotate(
                        angle: (_dx / w) * 0.2, child: widget.cards[t]),
                  ),
                ),
              ),
            ]),
          ),
        );
      }),
      const SizedBox(height: 4),
      Text('${t + 1} / $n',
          style: TextStyle(
              fontWeight: FontWeight.w700, color: widget.accent, fontSize: 14)),
    ]);
  }
}
