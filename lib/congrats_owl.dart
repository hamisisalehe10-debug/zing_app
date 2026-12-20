import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

class OwlCelebration extends StatefulWidget {
  final double size;
  const OwlCelebration({super.key, this.size = 260});
  @override
  State<OwlCelebration> createState() => _OwlCelebrationState();
}

class _OwlCelebrationState extends State<OwlCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600))
    ..forward();
  SMITrigger? _goal;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(() {
      if (!_fired && _c.value > 0.35 && _goal != null) {
        _fired = true;
        _goal!.fire();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Container(
      width: s,
      height: s * 1.15,
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(28)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) {
            final fly = Curves.easeOutCubic
                .transform((_c.value / 0.35).clamp(0.0, 1.0));
            final drop = Curves.bounceOut
                .transform(((_c.value - 0.35) / 0.45).clamp(0.0, 1.0));
            return Stack(children: [
              Positioned(top: 10, left: 14,
                  child: Icon(Icons.cloud_rounded, size: s * .22, color: const Color(0xFFD6EEFF))),
              Positioned(top: 30, right: 14,
                  child: Icon(Icons.cloud_rounded, size: s * .30, color: const Color(0xFFE6F4FF))),
              Align(
                alignment: Alignment(0, 1.3 - 1.5 * fly),
                child: SizedBox(
                  width: s * .7,
                  height: s * .7,
                  child: RiveAnimation.asset(
                    'assets/hos_owl.riv',
                    fit: BoxFit.contain,
                    onInit: (a) {
                      if (a.stateMachines.isEmpty) return;
                      final ctl = StateMachineController.fromArtboard(
                          a, a.stateMachines.first.name);
                      if (ctl == null) return;
                      a.addController(ctl);
                      _goal = ctl.findSMI('goal') as SMITrigger?;
                    },
                  ),
                ),
              ),
              Align(
                alignment: Alignment(.55, -1.6 + 1.5 * drop),
                child: Icon(Icons.emoji_events_rounded,
                    size: s * .26, color: const Color(0xFFFFB400)),
              ),
            ]);
          },
        ),
      ),
    );
  }
}
