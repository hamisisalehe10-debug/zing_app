import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'admin.dart';
import 'bottombar.dart';
import 'lang.dart';
import 'stats.dart';

const Color _ink = Color(0xFF1B2A41);
const Color _mute = Color(0xFF6B7785);
const Color _line = Color(0xFFE8EEF5);

TextStyle _f(double s,
        {FontWeight w = FontWeight.w600, Color c = _ink, double? h}) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c, height: h);

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});
  @override
  State<FeedbackScreen> createState() => _FeedbackState();
}

class _FeedbackState extends State<FeedbackScreen>
    with TickerProviderStateMixin {
  late TabController tc;
  bool isAdmin = false;

  int sat = 0;
  final List<int> lik = [-1, -1, -1];
  final box = TextEditingController();
  bool sending = false, done = false;

  String cat = 'lessons';
  final subj = TextEditingController();
  final msg = TextEditingController();
  bool tSending = false;

  List<Map<String, dynamic>> mine = [];
  bool mineLoading = true;
  String? mineErr;

  List<Map<String, dynamic>> inbox = [];
  bool inboxLoading = false;
  String? inboxErr;
  final Map<int, TextEditingController> reps = {};

  static const _qs = [
    [
      'The lessons, videos and quizzes helped me understand the subject.',
      'Masomo, video na quiz vilinisaidia kuelewa somo.'
    ],
    [
      'The app is easy to use and easy to find things in.',
      'App ni rahisi kutumia na kupata vitu.'
    ],
    [
      'HaSwa AI gives me helpful answers.',
      'HaSwa AI inanipa majibu yenye msaada.'
    ],
  ];
  static const _tag = ['Lessons helped', 'Easy to use', 'AI helpful'];
  static const _lk = [
    'Strongly Disagree',
    'Disagree',
    'Neutral',
    'Agree',
    'Strongly Agree'
  ];
  static const _lkSw = [
    'Sikubaliani kabisa',
    'Sikubaliani',
    'Sina uhakika',
    'Nakubali',
    'Nakubali kabisa'
  ];

  @override
  void initState() {
    super.initState();
    tc = TabController(length: 3, vsync: this);
    _checkAdmin();
    _loadMine();
  }

  @override
  void dispose() {
    tc.dispose();
    box.dispose();
    subj.dispose();
    msg.dispose();
    for (final c in reps.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _checkAdmin() async {
    try {
      final d = await Api.get('/api/admin.php?a=me');
      if (mounted && d['admin'] == true) {
        final old = tc;
        setState(() {
          isAdmin = true;
          inboxLoading = true;
          tc = TabController(length: 4, vsync: this, initialIndex: old.index);
        });
        WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
        _loadInbox();
      }
    } catch (_) {}
  }

  List<Map<String, dynamic>> _items(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : <Map<String, dynamic>>[];

  Future<void> _loadMine() async {
    final d = await Api.get('/api/feedback.php?a=mine');
    if (!mounted) return;
    setState(() {
      mineLoading = false;
      if (d['ok'] == true) {
        mine = _items(d['items']);
        mineErr = null;
      } else {
        mineErr = (d['error'] ??
                tr('Could not load your requests.',
                    'Imeshindwa kupakia maombi yako.'))
            .toString();
      }
    });
  }

  Future<void> _loadInbox() async {
    final d = await Api.get('/api/feedback.php?a=tickets');
    if (!mounted) return;
    setState(() {
      inboxLoading = false;
      if (d['ok'] == true) {
        inbox = _items(d['items']);
        inboxErr = null;
      } else {
        inboxErr = (d['error'] ?? 'Could not load.').toString();
      }
    });
  }

  void _snack(String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  Future<void> _sendSurvey() async {
    if (sat == 0 || lik.contains(-1)) {
      _snack(tr('Please answer the questions marked *.',
          'Tafadhali jibu maswali yenye *.'));
      return;
    }
    final b = StringBuffer('Satisfaction: $sat/5');
    for (var i = 0; i < lik.length; i++) {
      b.write('\n${_tag[i]}: ${_lk[lik[i]]}');
    }
    final c = box.text.trim();
    if (c.isNotEmpty) b.write('\nComment: $c');
    final type = sat >= 4 ? 'praise' : (sat <= 2 ? 'problem' : 'idea');
    setState(() => sending = true);
    final d = await Api.post('/api/feedback.php',
        {'a': 'send', 'rating': sat, 'type': type, 'msg': b.toString()});
    if (!mounted) return;
    setState(() => sending = false);
    if (d['ok'] == true) {
      box.clear();
      setState(() {
        done = true;
        sat = 0;
        for (var i = 0; i < lik.length; i++) {
          lik[i] = -1;
        }
      });
    } else {
      _snack((d['error'] ??
              tr('Not sent. Check your connection and try again.',
                  'Haikutumwa. Angalia intaneti ujaribu tena.'))
          .toString());
    }
  }

  Future<void> _sendTicket() async {
    final m = msg.text.trim();
    if (m.length < 5) {
      _snack(tr('Please describe the problem.', 'Tafadhali eleza tatizo.'));
      return;
    }
    setState(() => tSending = true);
    final d = await Api.post('/api/feedback.php', {
      'a': 'ticket',
      'cat': cat,
      'subject': subj.text.trim(),
      'msg': m
    });
    if (!mounted) return;
    setState(() => tSending = false);
    if (d['ok'] == true) {
      subj.clear();
      msg.clear();
      _snack(tr('Request sent. Replies appear under My Requests.',
          'Ombi limetumwa. Majibu yataonekana kwenye My Requests.'));
      _loadMine();
      tc.animateTo(2);
    } else {
      _snack((d['error'] ??
              tr('Not sent. Check your connection and try again.',
                  'Haikutumwa. Angalia intaneti ujaribu tena.'))
          .toString());
    }
  }

  Future<void> _reply(int id) async {
    final c = reps[id];
    final t = (c?.text ?? '').trim();
    if (t.length < 2) {
      _snack(tr('Write a reply first.', 'Andika jibu kwanza.'));
      return;
    }
    final d = await Api.post(
        '/api/feedback.php', {'a': 'reply', 'id': id, 'reply': t});
    if (!mounted) return;
    if (d['ok'] == true) {
      c?.clear();
      _snack(tr('Reply sent.', 'Jibu limetumwa.'));
      _loadInbox();
    } else {
      _snack((d['error'] ?? 'Not sent.').toString());
    }
  }

  String _catName(String k) {
    switch (k) {
      case 'account':
        return tr('Account & login', 'Akaunti na kuingia');
      case 'lessons':
        return tr('Lessons & content', 'Masomo na maudhui');
      case 'ai':
        return 'HaSwa AI';
      default:
        return tr('Other', 'Nyingine');
    }
  }

  Widget _card(Widget child) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _line),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))
            ]),
        child: child,
      );

  InputDecoration _dec(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: _f(13.5, w: FontWeight.w400, c: _mute),
      filled: true,
      fillColor: const Color(0xFFF3F6FA),
      counterText: '',
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none));

  Widget _btn(Color ac, String t, bool busy, VoidCallback on) => SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          onPressed: busy ? null : on,
          style: ElevatedButton.styleFrom(
              backgroundColor: ac,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16))),
          child: busy
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                      strokeWidth: 3, color: Colors.white))
              : Text(t, style: _f(15, c: Colors.white)),
        ),
      );

  Widget _qHead(Color ac, int n, String q, bool req) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$n.', style: _f(14, w: FontWeight.w700, c: ac)),
          const SizedBox(width: 8),
          Expanded(
              child: Text.rich(TextSpan(children: [
            TextSpan(text: q, style: _f(14, h: 1.35)),
            if (req)
              TextSpan(
                  text: ' *',
                  style: _f(14, w: FontWeight.w700, c: const Color(0xFFE5484D))),
          ]))),
        ]),
      );

  Widget _circ(Color ac, int i) {
    final on = sat == i;
    return GestureDetector(
      onTap: () => setState(() => sat = i),
      child: Container(
        width: 46,
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? ac : Color.alphaBlend(ac.withAlpha(20), Colors.white),
            border: Border.all(color: on ? ac : _line, width: 1.5)),
        child: Text('$i', style: _f(15, c: on ? Colors.white : _ink)),
      ),
    );
  }

  Widget _opt(Color ac, Color tint, int q, int o) {
    final on = lik[q] == o;
    return GestureDetector(
      onTap: () => setState(() => lik[q] = o),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
            color: on ? tint : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? ac : _line, width: 1.5)),
        child: Row(children: [
          Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: on ? ac : _mute, width: 2)),
              child: on
                  ? Center(
                      child: Container(
                          width: 10,
                          height: 10,
                          decoration:
                              BoxDecoration(shape: BoxShape.circle, color: ac)))
                  : null),
          const SizedBox(width: 12),
          Expanded(
              child: Text(tr(_lk[o], _lkSw[o]),
                  style: _f(13.5, w: FontWeight.w500))),
        ]),
      ),
    );
  }

  Widget _chip(Color ac, String key, IconData ic, String label) {
    final on = cat == key;
    return GestureDetector(
      onTap: () => setState(() => cat = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
            color: on ? ac : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: on ? ac : _line, width: 1.5)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ic, size: 17, color: on ? Colors.white : _mute),
          const SizedBox(width: 6),
          Text(label,
              style: _f(13, w: FontWeight.w600, c: on ? Colors.white : _ink)),
        ]),
      ),
    );
  }

  Widget _surveyTab(Color ac) {
    final tint = Color.alphaBlend(ac.withAlpha(24), Colors.white);
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (done)
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
              color: tint, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            Icon(Icons.check_circle_rounded, color: ac),
            const SizedBox(width: 10),
            Expanded(
                child: Text(
                    tr('Thank you! Your feedback was sent.',
                        'Asante! Maoni yako yametumwa.'),
                    style: _f(14, c: ac))),
          ]),
        ),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _qHead(
            ac,
            1,
            tr('How satisfied are you with your overall experience of using HaSwa?',
                'Umeridhika kiasi gani na uzoefu wako wa kutumia HaSwa?'),
            true),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 1; i <= 5; i++) _circ(ac, i),
        ]),
      ])),
      for (var q = 0; q < _qs.length; q++)
        _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _qHead(ac, q + 2, tr(_qs[q][0], _qs[q][1]), true),
          for (var o = 0; o < 5; o++) _opt(ac, tint, q, o),
        ])),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _qHead(ac, 5, tr('What should we improve? (optional)',
            'Tuboreshe nini? (si lazima)'), false),
        TextField(
            controller: box,
            minLines: 4,
            maxLines: 7,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            style: _f(14, w: FontWeight.w500),
            decoration: _dec(tr('Write your message here',
                'Andika ujumbe wako hapa'))),
      ])),
      _btn(ac, tr('Send', 'Tuma'), sending, _sendSurvey),
      const SizedBox(height: 20),
    ]);
  }

  Widget _supportTab(Color ac) {
    final cats = <List<Object>>[
      ['account', Icons.person_rounded, tr('Account & login', 'Akaunti na kuingia')],
      ['lessons', Icons.menu_book_rounded, tr('Lessons & content', 'Masomo na maudhui')],
      ['ai', Icons.auto_awesome_rounded, 'HaSwa AI'],
      ['other', Icons.help_rounded, tr('Other', 'Nyingine')],
    ];
    return ListView(padding: const EdgeInsets.all(16), children: [
      _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('What do you need help with?', 'Unahitaji msaada gani?'),
            style: _f(14)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final c in cats)
            _chip(ac, c[0] as String, c[1] as IconData, c[2] as String),
        ]),
        const SizedBox(height: 14),
        TextField(
            controller: subj,
            maxLength: 120,
            style: _f(14, w: FontWeight.w500),
            decoration: _dec(tr('Short title (optional)',
                'Kichwa kifupi (si lazima)'))),
        const SizedBox(height: 10),
        TextField(
            controller: msg,
            minLines: 5,
            maxLines: 8,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            style: _f(14, w: FontWeight.w500),
            decoration: _dec(tr('Describe the problem...', 'Eleza tatizo lako...'))),
        const SizedBox(height: 12),
        _btn(ac, tr('Send request', 'Tuma ombi'), tSending, _sendTicket),
      ])),
    ]);
  }

  Widget _ticket(Color ac, Map<String, dynamic> t, bool admin) {
    final answered = '${t['status']}' == 'answered';
    final rep = '${t['reply'] ?? ''}';
    final id = int.tryParse('${t['id']}') ?? 0;
    final sub = '${t['subject'] ?? ''}';
    final title = sub.isNotEmpty ? sub : _catName('${t['cat']}');
    final st = answered ? const Color(0xFF2EA44F) : const Color(0xFFFFB020);
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(title, style: _f(14.5, w: FontWeight.w700))),
        Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: st.withAlpha(30), borderRadius: BorderRadius.circular(12)),
            child: Text(answered ? tr('Answered', 'Imejibiwa') : tr('Open', 'Wazi'),
                style: _f(11.5, w: FontWeight.w700, c: st))),
      ]),
      if (admin)
        Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('${t['name'] ?? ''} · ${t['email'] ?? ''}',
                style: _f(12, w: FontWeight.w400, c: _mute))),
      const SizedBox(height: 6),
      Text('${t['msg'] ?? ''}', style: _f(13.5, w: FontWeight.w400, h: 1.4)),
      const SizedBox(height: 6),
      Text('${t['created_at'] ?? ''}'.split(' ').first,
          style: _f(11.5, w: FontWeight.w400, c: _mute)),
      if (rep.isNotEmpty)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Color.alphaBlend(ac.withAlpha(24), Colors.white),
              borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('Reply from HaSwa team', 'Jibu kutoka timu ya HaSwa'),
                style: _f(12, w: FontWeight.w700, c: ac)),
            const SizedBox(height: 4),
            Text(rep, style: _f(13.5, w: FontWeight.w400, h: 1.4)),
          ]),
        ),
      if (admin) ...[
        const SizedBox(height: 10),
        TextField(
            controller: reps.putIfAbsent(id, () => TextEditingController()),
            minLines: 2,
            maxLines: 5,
            maxLength: 800,
            style: _f(13.5, w: FontWeight.w500),
            decoration: _dec(tr('Write a reply...', 'Andika jibu...'))),
        const SizedBox(height: 8),
        _btn(ac, tr('Send reply', 'Tuma jibu'), false, () => _reply(id)),
      ],
    ]));
  }

  Widget _list(Color ac, bool loadingNow, String? err, List<Map<String, dynamic>> l,
      Future<void> Function() refresh, bool admin) {
    if (loadingNow) return Center(child: CircularProgressIndicator(color: ac));
    return RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            if (err != null)
              Text(err, style: _f(13.5, w: FontWeight.w500, c: _mute)),
            if (err == null && l.isEmpty)
              Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: Column(children: [
                    Icon(Icons.inbox_rounded, size: 46, color: ac.withAlpha(120)),
                    const SizedBox(height: 10),
                    Text(tr('No requests yet.', 'Bado hakuna maombi.'),
                        style: _f(14, c: _mute)),
                    const SizedBox(height: 4),
                    Text(
                        tr('Technical support requests appear here.',
                            'Maombi ya msaada wa kiufundi yataonekana hapa.'),
                        textAlign: TextAlign.center,
                        style: _f(12.5, w: FontWeight.w400, c: _mute)),
                  ])),
            for (final t in l) _ticket(ac, t, admin),
          ]),
    );
  }

  Widget _page(Color ac) {
    final kb = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        backgroundColor: ac,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Text(tr('Feedback & Support', 'Maoni na Msaada'),
            style: _f(17, c: Colors.white)),
        actions: [
          if (isAdmin)
            IconButton(
                tooltip: 'Admin',
                icon: const Icon(Icons.admin_panel_settings_rounded),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AdminScreen()))),
        ],
      ),
      body: Column(children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    tr('Share feedback, get technical help and follow your requests',
                        'Tuma maoni, pata msaada wa kiufundi na fuatilia maombi yako'),
                    style: _f(13, w: FontWeight.w400, c: _mute, h: 1.4)))),
        TabBar(
          controller: tc,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: ac,
          unselectedLabelColor: _ink,
          indicatorColor: ac,
          dividerColor: _line,
          labelStyle: _f(13.5),
          unselectedLabelStyle: _f(13.5, w: FontWeight.w500),
          tabs: [
            Tab(text: tr('Feedback', 'Maoni')),
            Tab(text: tr('Technical Support', 'Msaada wa Kiufundi')),
            Tab(text: tr('My Requests', 'Maombi Yangu')),
            if (isAdmin) Tab(text: tr('Inbox', 'Kikasha')),
          ],
        ),
        Expanded(
            child: TabBarView(controller: tc, children: [
          _surveyTab(ac),
          _supportTab(ac),
          _list(ac, mineLoading, mineErr, mine, _loadMine, false),
          if (isAdmin) _list(ac, inboxLoading, inboxErr, inbox, _loadInbox, true),
        ])),
      ]),
      bottomNavigationBar: kb ? null : const ZingBottomBar(current: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    ZTheme.ensureLoaded();
    return ValueListenableBuilder<Color>(
        valueListenable: ZTheme.accent, builder: (_, ac, __) => _page(ac));
  }
}
