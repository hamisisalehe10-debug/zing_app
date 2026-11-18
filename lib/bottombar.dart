import 'package:flutter/material.dart';
import 'feed.dart';
import 'league.dart';

class ZingBottomBar extends StatelessWidget {
  final int current; // 0 = home, 1 = feed, 2 = leagues
  const ZingBottomBar({super.key, required this.current});

  void _tap(BuildContext c, int i) {
    if (i == current) return;
    final nav = Navigator.of(c);
    if (i == 0) {
      nav.pop();
      return;
    }
    final Widget page = i == 1 ? const FeedScreen() : const LeagueScreen();
    final route = MaterialPageRoute<void>(builder: (_) => page);
    if (current == 0) {
      nav.push(route);
    } else {
      nav.pushReplacement(route);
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
          border: Border.all(
              color: on ? const Color(0xFF1CB0F6) : Colors.transparent, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(icon, size: 32, color: on ? col : const Color(0xFFAFAFAF)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE5E5E5), width: 2))),
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: SafeArea(
          top: false,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _item(context, 0, Icons.home_rounded, const Color(0xFFFFB020)),
            _item(context, 1, Icons.public_rounded, const Color(0xFF08C49A)),
            _item(context, 2, Icons.emoji_events_rounded, const Color(0xFFE5484D)),
          ]),
        ),
      );
}
