import 'experiments_screen.dart';
import 'shelf_screen.dart';
import 'package:flutter/material.dart';
import 'debate.dart';
import 'cases.dart';
import 'events.dart';
import 'classes.dart';
import 'extras.dart';
import 'teacher.dart';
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
import 'exams.dart';
import 'daily.dart';
import 'stories.dart';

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
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [
        const _AnnounceCard(),
        Container(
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
      ),
    ]);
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

  //MENUGRID
  Widget _row(IconData ic, String title, String sub, VoidCallback go,
      {Widget? badge}) {
    final w = (MediaQuery.of(sheet).size.width - 28 - 16) / 3;
    return SizedBox(
      width: w,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.pop(sheet);
          go();
        },
        child: Container(
          height: 92,
          padding: const EdgeInsets.fromLTRB(6, 10, 6, 6),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE8EEF5))),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Stack(clipBehavior: Clip.none, children: [
              Icon(ic, size: 28, color: const Color(0xFF222B38)),
              if (badge != null) Positioned(right: -8, top: -6, child: badge),
            ]),
            const SizedBox(height: 6),
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: _p(12.5, FontWeight.w600, _ink)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                margin: const EdgeInsets.only(top: 14, bottom: 10),
                width: 120,
                height: 6,
                decoration: BoxDecoration(
                    color: ZTheme.accent.value, borderRadius: BorderRadius.circular(3))),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
            _row(Icons.menu_book_rounded, tr('Books', 'Vitabu'),
                tr('Accessible digital textbooks', 'Vitabu vya kidijitali'),
                () => _push(const BooksIntroScreen())),
            _row(Icons.today_rounded, tr('Today', 'Leo'),
                tr('Word and challenge', 'Neno na changamoto'),
                () => _push(const DailyScreen())),
            _row(Icons.auto_stories_rounded, tr('Stories', 'Hadithi'),
                tr('Listen and read', 'Sikiliza na usome'),
                () => _push(const StoryList())),
            _row(Icons.science_rounded, tr('Experiments', 'Majaribio'),
                tr('Virtual science labs', 'Maabara za kidijitali'), () => _push(const ExperimentsScreen())),
            _row(Icons.biotech_rounded, tr('Laboratory Instruments', 'Vifaa vya Maabara'),
                tr('3D shelf of lab equipment', 'Rafu ya vifaa vya maabara kwa 3D'), () => _push(const ShelfScreen())),
            _row(Icons.bar_chart_rounded,
                tr('Learning Statistics', 'Takwimu za Kujifunza'),
                tr('Progress \u2022 Analytics', 'Maendeleo \u2022 Uchambuzi'), () => _push(const ZingStatsScreen())),
            _row(Icons.assignment_rounded, tr('Examinations', 'Mitihani'),
                tr('Exams \u2022 Results', 'Mitihani \u2022 Matokeo'),
                () => _push(const ExamsScreen())),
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
            _row(Icons.school_rounded, tr('Teacher', 'Mwalimu'),
                tr('Get your teacher badge', 'Pata beji ya mwalimu'),
                () => _push(const TeacherHubScreen())),
            _row(Icons.people_alt_rounded, tr('Study Partner', 'Mshirika wa Kusoma'),
                tr('Study together \u2022 Streaks', 'Someni pamoja \u2022 Streak'),
                () => _push(const PartnerScreen())),
            _row(Icons.card_giftcard_rounded, tr('Invite Friends', 'Alika Marafiki'),
                tr('Get free premium days', 'Pata siku za premium bure'),
                () => _push(const ReferralScreen())),
            _row(Icons.groups_rounded, tr('Classes', 'Madarasa'),
                tr('Join or manage a class', 'Jiunge au simamia darasa'),
                () => _push(const ClassesScreen())),
            _row(Icons.record_voice_over_rounded, tr('Debate', 'Mdahalo'),
                tr('Speak \u2022 Win certificates', 'Zungumza \u2022 Shinda vyeti'),
                () => _push(const DebateHomeScreen())),
            _row(Icons.celebration_rounded, tr('Events', 'Matukio'),
                tr('Special offers', 'Offers maalum'),
                () => _push(const EventsScreen())),
            _row(Icons.search_rounded, tr('Detective cases', 'Kesi za Mpelelezi'),
                tr('Solve real problems', 'Tatua matatizo halisi'),
                () => _push(const CasesScreen())),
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
                ]),
              ),
            ]),
          ),
        ),
      );
}

class _Ann {
  static final ValueNotifier<Map<String, dynamic>?> cur = ValueNotifier(null);
  static DateTime? _at;
  static bool _busy = false;

  static Future<void> load() async {
    if (_busy) return;
    if (_at != null && DateTime.now().difference(_at!).inSeconds < 60) return;
    _busy = true;
    try {
      final d = await Api.get('/api/announcements.php?a=current&form=${await ExamPrefs.getForm()}');
      if (d['error'] == null) {
        final a = d['announcement'];
        cur.value = a is Map ? Map<String, dynamic>.from(a) : null;
        _at = DateTime.now();
      }
    } finally {
      _busy = false;
    }
  }

  static Future<void> dismiss() async {
    final a = cur.value;
    if (a == null) return;
    cur.value = null;
    await Api.post('/api/announcements.php?a=seen', {'id': a['id']});
  }
}

class _AnnounceCard extends StatefulWidget {
  const _AnnounceCard();
  @override
  State<_AnnounceCard> createState() => _AnnounceCardState();
}

class _AnnounceCardState extends State<_AnnounceCard> {
  @override
  void initState() {
    super.initState();
    _Ann.load();
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<Map<String, dynamic>?>(
        valueListenable: _Ann.cur,
        builder: (_, a, __) {
          if (a == null) return const SizedBox.shrink();
          final body = (a['body'] ?? '').toString();
          return ValueListenableBuilder<Color>(
            valueListenable: ZTheme.accent,
            builder: (_, ac, __) => Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
              decoration: BoxDecoration(
                color: ac,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(18)),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x2E000000),
                      blurRadius: 10,
                      offset: Offset(0, -3))
                ],
              ),
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.campaign_rounded,
                            color: Colors.white, size: 24)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                          Text('${a['title'] ?? ''}',
                              style: _p(14, FontWeight.w700, Colors.white)),
                          if (body.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(body,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: _p(12.5, FontWeight.w400, Colors.white)),
                          ],
                        ])),
                    IconButton(
                        onPressed: _Ann.dismiss,
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(Icons.close_rounded,
                            color: Colors.white, size: 20)),
                  ]),
            ),
          );
        },
      );
}

void refreshAnnouncements() {
  _Ann._at = null;
  _Ann.load();
}
