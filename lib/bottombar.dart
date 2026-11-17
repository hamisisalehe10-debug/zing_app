import 'package:flutter/material.dart';
import 'feed.dart';

class ZingBottomBar extends StatelessWidget {
  final int current; // 0 = home, 1 = feed
  const ZingBottomBar({super.key, required this.current});

  void _tap(BuildContext c, int i) {
    if (i == current) return;
    if (i == 1) {
      Navigator.of(c).push(MaterialPageRoute(builder: (_) => const FeedScreen()));
    } else {
      Navigator.of(c).pop();
    }
  }

  Widget _item(BuildContext c, int i, IconData icon, Color col) {
    final on = current == i;
    return GestureDetector(
      onTap: () => _tap(c, i),
      child: Container(
        width: 76,
        height: 52,
        decoration: BoxDecoration(
          color: on ? const Color(0xFFDDF4FF) : Colors.transparent,
          border: Border.all(color: on ? const Color(0xFF1CB0F6) : Colors.transparent, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, size: 32, color: on ? col : const Color(0xFFAFAFAF)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
            color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE5E5E5), width: 2))),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: SafeArea(
          top: false,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _item(context, 0, Icons.home_rounded, const Color(0xFFFFB020)),
            _item(context, 1, Icons.public_rounded, const Color(0xFF08C49A)),
          ]),
        ),
      );
}
