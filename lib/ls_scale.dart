import 'package:flutter/widgets.dart';

/// Makes lesson text slightly larger, unless the phone font is already large.
class LsScale extends StatelessWidget {
  final Widget child;
  const LsScale({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final cur = MediaQuery.textScalerOf(context).scale(10) / 10;
    if (cur > 1.05) return child;
    return MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: const TextScaler.linear(1.12)),
      child: child,
    );
  }
}
