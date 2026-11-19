import 'package:flutter/material.dart';
import 'chat.dart';
import 'feed.dart';
import 'feedback.dart';
import 'league.dart';

class ZingBottomBar extends StatelessWidget {
  final int current; // 0 home, 1 feed, 2 leagues, 3 chat, 4 feedback
  const ZingBottomBar({super.key, required this.current});

  void _tap(BuildContext c, int i) {
    if (i == current) return;
    final nav = Navigator.of(c);
    if (i == 0) {
      nav.pop();
      return;
    }
    final Widget page = i == 1
        ? const FeedScreen()
        : i == 2
            ? const LeagueScreen()
            : i == 3
                ? const ChatListScreen()
                : const FeedbackScreen();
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
        width: 62,
        height: 52,
        decoration: BoxDecoration(
          color: on ? const Color(0xFFDDF4FF) : Colors.transparent,
          border: Border.all(
              color: on ? const Color(0xFF1CB0F6) : Colors.transparent, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
          Icon(icon, size: 30, color: on ? col : const Color(0xFFAFAFAF)),
          if (i == 3)
            Positioned(
              right: 4,
              top: 2,
              child: ValueListenableBuilder<int>(
                valueListenable: Chat.unread,
                builder: (_, n, __) => n > 0
                    ? Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        constraints: const BoxConstraints(minWidth: 17),
                        decoration: BoxDecoration(
                            color: const Color(0xFFFF4B4B),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white, width: 1.5)),
                        child: Text(n > 99 ? '99+' : '$n',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w900)),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
        ]),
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
            _item(context, 3, Icons.chat_bubble_rounded, const Color(0xFF1CB0F6)),
            _item(context, 4, Icons.rate_review_rounded, const Color(0xFFA560E8)),
          ]),
        ),
      );
}
