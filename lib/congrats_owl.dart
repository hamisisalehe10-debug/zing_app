import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

class OwlCelebration extends StatelessWidget {
  final double size;
  const OwlCelebration({super.key, this.size = 240});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: RiveAnimation.asset(
        'assets/hos_owl.riv',
        fit: BoxFit.contain,
        onInit: (artboard) {
          final c = StateMachineController.fromArtboard(
              artboard, artboard.stateMachines.first.name);
          if (c == null) return;
          artboard.addController(c);
          (c.findSMI('goal') as SMITrigger?)?.fire();
        },
      ),
    );
  }
}
