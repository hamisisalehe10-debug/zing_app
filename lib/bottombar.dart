import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'stats.dart';
import 'api.dart';
import 'chat.dart';
import 'feed.dart';
import 'feedback.dart';
import 'profile.dart';
import 'topbar.dart';
import 'lang.dart';
import 'books.dart';
import 'za.dart';

const Color _b1 = Color(0xFF0B79C7);
const Color _off = Color(0xFF8A97A6);
const Color _ink = Color(0xFF1B2A41);

TextStyle _p(double s, FontWeight w, Color c) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

/// current: 0 = Home, 1 = AI assistant, 2 = More (and screens opened from it)
class ZingBottomBar extends StatelessWidget {
  final int current;
  const ZingBottomBar({super.key, required this.current});

  void _home(BuildContext c) {
    if (current == 0) return;
    Navigator.of(c).popUntil((r) => r.isFirst);
  }

  void _ai(BuildContext c) {
    if (current == 1) return;
    final nav = Navigator.of(c);
    final route = MaterialPageRoute<void>(builder: (_) => const ZaScreen());
    if (current == 0) {
      nav.push(route);
    } else {
      nav.pushReplacement(route);
    }
  }

  void _more(BuildContext c) {
    showModalBottomSheet<void>(
      context: c,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFBFCFE),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (sc) => _MoreSheet(parent: c, sheet: sc),
    );
  }

  Widget _item(IconData icon, String label, bool on, VoidCallback onTap,
      {Widget? badge}) {
    ZTheme.ensureLoaded();
    return Expanded(
      child: ValueListenableBuilder<Color>(
        valueListenable: ZTheme.accent,
        builder: (_, ac, __) => InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [
                Icon(icon, size: 30, color: on ? ac : _off),
                if (badge != null) Positioned(right: -4, top: -2, child: badge),
              ]),
              const SizedBox(height: 4),
              Text(label,
                  style: _p(12.5, on ? FontWeight.w700 : FontWeight.w500,
                      on ? ac : _off)),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE8EEF5)))),
        child: SafeArea(
          top: false,
          child: Row(children: [
            _item(Icons.home_rounded, tr('Home', 'Nyumbani'), current == 0,
                () => _home(context)),
            _item(Icons.auto_awesome_rounded,
                tr('HaSwa AI', 'HaSwa AI'), current == 1,
                () => _ai(context)),
            _item(Icons.menu_rounded, tr('More', 'Zaidi'), current == 2,
                () => _more(context),
                badge: ValueListenableBuilder<int>(
                    valueListenable: Chat.unread,
                    builder: (_, n, __) => n > 0
                        ? Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                                color: const Color(0xFFFF4B4B),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 1.5)))
                        : const SizedBox.shrink())),
          ]),
        ),
      );
}

class _MoreSheet extends StatelessWidget {
  final BuildContext parent, sheet;
  const _MoreSheet({required this.parent, required this.sheet});

  void _toast(String t) {
    ScaffoldMessenger.of(parent)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  void _push(Widget w) {
    Navigator.of(parent).push(MaterialPageRoute<void>(builder: (_) => w));
  }

  void _soon() => _toast(tr('Coming soon.', 'Inakuja hivi karibuni.'));

  Future<void> _profile() async {
    final d = await Api.get('/api/me.php');
    if (!parent.mounted) return;
    if (d['error'] != null) {
      _toast(tr('Could not open your profile. Try again.',
          'Imeshindwa kufungua wasifu wako. Jaribu tena.'));
      return;
    }
    _push(ProfileScreen(me: Me(d)));
  }

  //ROWSCALED
  Widget _row(IconData ic, String title, String sub, VoidCallback go,
      {Widget? badge}) {
    return InkWell(
      onTap: () {
        Navigator.pop(sheet);
        go();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Color(0xFFE8EEF5)))),
        child: Row(children: [
          SizedBox(
              width: 30,
              child: Stack(clipBehavior: Clip.none, children: [
                Icon(ic, size: 24, color: const Color(0xFF222B38)),
                if (badge != null) Positioned(right: 0, top: -4, child: badge),
              ])),
          const SizedBox(width: 14),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: _p(18, FontWeight.w600, _ink)),
            const SizedBox(height: 2),
            Text(sub, style: _p(13.5, FontWeight.w400, _off)),
          ])),
          const Icon(Icons.chevron_right_rounded, color: _off),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                margin: const EdgeInsets.only(top: 14, bottom: 10),
                width: 120,
                height: 6,
                decoration: BoxDecoration(
                    color: ZTheme.accent.value, borderRadius: BorderRadius.circular(3))),
            _row(Icons.menu_book_rounded, tr('Books', 'Vitabu'),
                tr('Accessible digital textbooks', 'Vitabu vya kidijitali'),
                () => _push(const BooksIntroScreen())),
            _row(Icons.science_rounded, tr('Experiments', 'Majaribio'),
                tr('Virtual science labs', 'Maabara za kidijitali'), _soon),
            _row(Icons.headphones_rounded, tr('Audio', 'Sauti'),
                tr('Listen \u2022 Learn on the go', 'Sikiliza \u2022 Jifunze popote'), _soon),
            _row(Icons.bar_chart_rounded,
                tr('Learning Statistics', 'Takwimu za Kujifunza'),
                tr('Progress \u2022 Analytics', 'Maendeleo \u2022 Uchambuzi'), () => _push(const ZingStatsScreen())),
            _row(Icons.chat_bubble_rounded, tr('Chat', 'Gumzo'),
                tr('Message other learners', 'Wasiliana na wanafunzi wengine'),
                () => _push(const ChatListScreen()),
                badge: ValueListenableBuilder<int>(
                    valueListenable: Chat.unread,
                    builder: (_, n, __) => n > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                                color: const Color(0xFFFF4B4B),
                                borderRadius: BorderRadius.circular(9)),
                            child: Text(n > 99 ? '99+' : '$n',
                                style: _p(10, FontWeight.w700, Colors.white)))
                        : const SizedBox.shrink())),
            _row(Icons.public_rounded, tr('Posts', 'Machapisho'),
                tr('Community feed', 'Jamii ya wanafunzi'),
                () => _push(const FeedScreen())),
            _row(Icons.rate_review_rounded, tr('Feedback', 'Maoni'),
                tr('Tell us what to improve', 'Tuambie tuboreshe nini'),
                () => _push(const FeedbackScreen())),
            _row(Icons.account_circle_rounded,
                tr('Account Settings', 'Mipangilio ya Akaunti'),
                tr('Profile \u2022 Personal details \u2022 Logout',
                    'Wasifu \u2022 Taarifa binafsi \u2022 Toka'),
                _profile),
            _row(Icons.palette_rounded, tr('Theme', 'Mandhari'),
                tr('Colour \u2022 Look', 'Rangi \u2022 Muonekano'),
                () => _push(const ZingThemeScreen())),
            const SizedBox(height: 8),
          ]),
        ),
      );
}
