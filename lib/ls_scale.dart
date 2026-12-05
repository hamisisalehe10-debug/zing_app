import 'package:flutter/widgets.dart';

/// Makes lesson text larger. The whole app runs at 85% of the phone font
/// size (see main.dart); this lifts it for lesson pages only.
class LsScale extends StatelessWidget {
  final Widget child;
  final double k;
  const LsScale({super.key, required this.child, this.k = 1.25});
  @override
  Widget build(BuildContext context) {
    final cur = MediaQuery.textScalerOf(context).scale(10) / 10;
    if (cur > 1.0) return child;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(k)),
      child: child,
    );
  }
}
