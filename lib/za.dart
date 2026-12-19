import 'za_icons.dart';
import 'za_cfg.dart';
import 'za_extra.dart';
import 'package:google_fonts/google_fonts.dart';
import 'za_ui.dart';
import 'stats.dart';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'extras.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'bottombar.dart';
import 'lang.dart';
import 'lesson.dart';
import 'topic.dart';
import 'package:gpt_markdown/gpt_markdown.dart';
import 'za_blocks.dart' hide ZaQuiz;
import 'za_livebar.dart';
import 'za_livesheet.dart';
import 'za_stream.dart';
import 'myvoice.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:share_plus/share_plus.dart';

const Color _navy = Color(0xFF101F35);
const Color _line = Color(0xFFE3E0D3);
const Color _grey = Color(0xFF777777);
const Color _tieInk = Color(0xFF141413);
const Color _tieMute = Color(0xFF6B6A63);
const Color _gemBg = Color(0xFFEFEDE4);
const Color _paper = Color(0xFFF5F4ED);
const LinearGradient _gemGrad = LinearGradient(
    colors: [Color(0xFF4285F4), Color(0xFF9B72CB), Color(0xFFD96570)]);

/// Gemini-style gradient sparkle. spin = true while the AI is thinking.
class _GemStar extends StatefulWidget {
  final double size;
  final bool spin;
  const _GemStar({this.size = 22, this.spin = false});
  @override
  State<_GemStar> createState() => _GemStarState();
}

class _GemStarState extends State<_GemStar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void initState() {
    super.initState();
    if (widget.spin) _c.repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Transform.rotate(
            angle: 0,
            child: Transform.scale(
              scale: widget.spin ? 0.88 + 0.26 * Curves.easeInOut.transform(_c.value) : 1,
              child: SvgPicture.string(kHaswaBot,
                  width: widget.size + 4, height: widget.size + 4),
            ),
          ));
}
TextStyle _zp(double s,
        {FontWeight w = FontWeight.w600, Color c = _tieInk, double? h}) =>
    GoogleFonts.inter(fontSize: s, fontWeight: w, color: c, height: h);

const Map<String, String> _imgHeaders = {
  'User-Agent': 'Zing-ZA/1.0 (https://zingapp.alwaysdata.net)'
};

TextStyle _t(double s,
        {FontWeight w = FontWeight.w600, Color c = _navy, double? h}) =>
    TextStyle(fontSize: s, fontWeight: w, color: c, height: h);

String _s(dynamic x) => (x ?? '').toString();
List<Map> _l(dynamic v) => v is List ? v.whereType<Map>().toList() : <Map>[];

Future<void> _open(BuildContext c, String url) async {
  if (url.isEmpty) return;
  var ok = false;
  try {
    ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && c.mounted) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(
        content: Text(tr('Link copied: ', 'Kiungo kimenakiliwa: ') + url)));
  }
}

String _when(dynamic ts) {
  final t = int.tryParse(_s(ts)) ?? 0;
  if (t == 0) return '';
  final d = DateTime.fromMillisecondsSinceEpoch(t * 1000);
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
  String two(int n) => n.toString().padLeft(2, '0');
  final hm = '${two(d.hour)}:${two(d.minute)}';
  if (days <= 0) return tr('Today', 'Leo') + ' · $hm';
  if (days == 1) return tr('Yesterday', 'Jana') + ' · $hm';
  if (days < 7) return tr('$days days ago', 'Siku $days zilizopita');
  return '${d.day}/${d.month}/${d.year}';
}

IconData _icon(String k) {
  switch (k) {
    case 'zing':
      return Icons.menu_book_rounded;
    case 'wiki':
      return Icons.language_rounded;
    case 'commons':
      return Icons.photo_library_rounded;
    case 'ddg':
      return Icons.search_rounded;
    case 'ai':
      return Icons.auto_awesome_rounded;
    default:
      return Icons.help_outline_rounded;
  }
}

Color _color(String k) {
  switch (k) {
    case 'zing':
      return const Color(0xFF08C49A);
    case 'wiki':
      return const Color(0xFF1CB0F6);
    case 'commons':
      return const Color(0xFFFFB020);
    case 'ddg':
      return const Color(0xFFE5484D);
    case 'ai':
      return ZTheme.accent.value;
    default:
      return _grey;
  }
}

String _label(String k) {
  switch (k) {
    case 'zing':
      return tr('From your Zing lesson', 'Kutoka somo la Zing');
    case 'wiki':
      return 'Wikipedia';
    case 'ddg':
      return 'DuckDuckGo';
    case 'ai':
      return tr('HaSwa AI answer', 'Jibu la HaSwa AI');
    default:
      return 'HaSwa AI';
  }
}

class _Msg {
  final bool me;
  final String text;
  final Map? data;
  bool photo = false;
  final GlobalKey key = GlobalKey();
  _Msg.me(this.text)
      : me = true,
        data = null;
  _Msg.answer(Map d)
      : me = false,
        text = '',
        data = d;
  _Msg.err(this.text)
      : me = false,
        data = null;
}

class _Hist {
  static final Set<String> deleted = {};
}

class ZaScreen extends StatefulWidget {
  final String? initialQ;
  const ZaScreen({super.key, this.initialQ});
  @override
  State<ZaScreen> createState() => _ZaState();
}

class _ZaState extends State<ZaScreen> {
  Timer? _cfgTimer;
  void _cfgTick() {
    if (mounted) setState(() {});
  }

  bool _qAuto = false;
  bool _liveOn = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final q = widget.initialQ;
    if (!_qAuto && q != null && q.trim().isNotEmpty) {
      _qAuto = true;
      _autoAsk(q.trim());
    }
  }

  Future<void> _autoAsk(String q) async {
    for (var i = 0; i < 50; i++) {
      if (!mounted) return;
      if (!loading && !busy) {
        _ask(q);
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  final ctl = TextEditingController();
  final sc = ScrollController();
  final List<_Msg> msgs = [];
  bool busy = false;
  bool loading = false;
  bool guided = false;
  int step = 0;
  String? chatId;
  String name = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    ZaCfg.rev.addListener(_cfgTick);
    MyVoice.askData = (int bytes) async {
      if (!mounted) return false;
      final mb = (bytes / 1048576).ceil();
      final r = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          title: Text(tr('Download voice?', 'Pakua sauti?')),
          content: Text(tr('The voice model is about $mb MB. Download now using mobile data?', 'Model ya sauti ni takriban MB $mb. Pakua sasa kwa data?')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Later', 'Baadaye'))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Download', 'Pakua'))),
          ],
        ),
      );
      return r == true;
    };
    ZaCfg.load().whenComplete(MyVoice.start);
    ZaStyles.loadPrefs().then((_) {
      if (mounted) setState(() {});
    });
    ZaStyles.loadMeta();
    _cfgTimer = Timer.periodic(
        const Duration(seconds: 60), (_) => ZaCfg.load());
    ZaCfg.load().then((_) {
      if (mounted) setState(() {});
    });
    _hello();
  }

  @override
  void dispose() {
    ZaCfg.rev.removeListener(_cfgTick);
    _cfgTimer?.cancel();
    _timer?.cancel();
    ctl.dispose();
    sc.dispose();
    super.dispose();
  }

  Future<void> _hello() async {
    try {
      final d = await Api.post('/api/za.php', {'a': 'list'});
      if (!mounted) return;
      final n = _s(d['name']);
      if (n.isNotEmpty) setState(() => name = n);
    } catch (_) {}
  }

  void _toEnd({GlobalKey? to}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = to?.currentContext;
      if (c != null) {
        Scrollable.ensureVisible(c,
            duration: const Duration(milliseconds: 300), alignment: 0.0);
        return;
      }
      if (sc.hasClients) {
        sc.animateTo(sc.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut);
      }
    });
  }

  void _regen() {
    if (busy || loading) return;
    var i = msgs.length - 1;
    while (i >= 0 && !msgs[i].me) {
      i--;
    }
    if (i < 0) return;
    final q = msgs[i].text;
    setState(() => msgs.removeRange(i, msgs.length));
    _ask(q);
  }

  void _newChat() {
    if (busy) return;
    _timer?.cancel();
    FocusScope.of(context).unfocus();
    setState(() {
      msgs.clear();
      chatId = null;
      loading = false;
    });
  }

  Future<void> _openHistory() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    final r = await Navigator.of(context).push<String>(
        MaterialPageRoute<String>(
            builder: (_) => _HistoryScreen(currentId: chatId)));
    if (!mounted) return;
    if (chatId != null && _Hist.deleted.contains(chatId)) _newChat();
    _Hist.deleted.clear();
    if (r != null && r.isNotEmpty) await _load(r);
  }

  Future<void> _load(String id) async {
    setState(() => loading = true);
    Map d;
    try {
      d = await Api.post('/api/za.php', {'a': 'load', 'id': id});
    } catch (_) {
      d = {};
    }
    if (!mounted) return;
    if (d['ok'] != true) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Could not open that chat.',
              'Imeshindwa kufungua mazungumzo hayo.'))));
      return;
    }
    final list = <_Msg>[];
    for (final m in _l(d['messages'])) {
      if (_s(m['role']) == 'me') {
        list.add(_Msg.me(_s(m['text'])));
      } else if (m['data'] is Map) {
        list.add(_Msg.answer(m['data'] as Map));
      }
    }
    setState(() {
      msgs
        ..clear()
        ..addAll(list);
      chatId = id;
      loading = false;
    });
    _toEnd();
  }

  Future<void> _ask([String? preset]) async {
    final q = (preset ?? ctl.text).trim();
    if (q.length < 2 || busy || loading) return;
    ctl.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      msgs.add(_Msg.me(q));
      busy = true;
      step = 0;
    });
    _toEnd();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) {
      if (mounted && step < ZaStyles.thinking.length - 1) setState(() => step++);
    });
    Map d;
    try {
      d = await Api.post(
          '/api/za.php', {
        'a': 'ask',
        'q': q,
        'chat_id': chatId ?? '',
        'mode': guided ? 'guided' : '',
        'style': ZaStyles.style,
        'lang': ZaStyles.lang
      });
    } catch (_) {
      d = {};
    }
    _timer?.cancel();
    if (!mounted) return;
    _Msg m;
    if (d['ok'] == true) {
      final cid = _s(d['chat_id']);
      if (cid.isNotEmpty) chatId = cid;
      final n = _s(d['name']);
      if (n.isNotEmpty) name = n;
      m = _Msg.answer(d);
    } else {
      final e = _s(d['error']);
      m = _Msg.err(e.isNotEmpty
          ? e
          : tr('I could not reach HaSwa AI. Check your internet and try again.',
              'Sikuweza kufikia HaSwa AI. Angalia intaneti kisha jaribu tena.'));
    }
    setState(() {
      busy = false;
      ZaStream.arm();
      msgs.add(m);
    });
    _toEnd(to: m.data != null ? m.key : null);
  }

  Future<void> _pickPhoto() async {
    if (busy || loading) return;
    final src = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (c) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: Text(tr('Take a photo', 'Piga picha')),
                  onTap: () => Navigator.pop(c, ImageSource.camera)),
              ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: Text(tr('Choose from gallery', 'Chagua kutoka gallery')),
                  onTap: () => Navigator.pop(c, ImageSource.gallery)),
              ListTile(
                  leading: Icon(guided ? Icons.menu_book : Icons.menu_book_outlined),
                  title: Text(tr('Guided learning', 'Jifunze hatua kwa hatua')),
                  subtitle: Text(guided
                      ? tr('On. Tap to turn off', 'Imewashwa. Bonyeza kuzima')
                      : tr('Get step-by-step help', 'Pata msaada hatua kwa hatua')),
                  onTap: () {
                    setState(() => guided = !guided);
                    Navigator.pop(c);
                  }),
            ])));
    if (src == null || !mounted) return;
    try {
      final f = await ImagePicker().pickImage(
          source: src, maxWidth: 1280, maxHeight: 1280, imageQuality: 80);
      if (f == null) return;
      final bytes = await f.readAsBytes();
      await _askPhoto(base64Encode(bytes));
    } catch (_) {}
  }

  Future<void> _askPhoto(String b64) async {
    if (busy || loading || !mounted) return;
    final note = ctl.text.trim();
    ctl.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      msgs.add((_Msg.me(note.isEmpty ? tr('Photo homework', 'Kazi ya nyumbani (picha)') : note)..photo = true));
      busy = true;
      step = 0;
    });
    _toEnd();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) {
      if (mounted && step < ZaStyles.thinking.length - 1) setState(() => step++);
    });
    Map d;
    try {
      d = await Api.post('/api/za.php',
          {'a': 'photo', 'img': b64, 'q': note, 'chat_id': chatId ?? ''});
    } catch (_) {
      d = {};
    }
    _timer?.cancel();
    if (!mounted) return;
    _Msg m;
    if (d['ok'] == true) {
      final cid = _s(d['chat_id']);
      if (cid.isNotEmpty) chatId = cid;
      m = _Msg.answer(d);
    } else {
      final e = _s(d['error']);
      m = _Msg.err(e.isNotEmpty
          ? e
          : tr('I could not reach HaSwa AI. Check your internet and try again.',
              'Sikuweza kufikia HaSwa AI. Angalia intaneti kisha jaribu tena.'));
    }
    setState(() {
      busy = false;
      ZaStream.arm();
      msgs.add(m);
    });
    _toEnd(to: m.data != null ? m.key : null);
  }

  Widget _hbtn(Color ac, IconData ic, String tip, VoidCallback? on,
          {bool primary = false}) =>
      Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Tooltip(
          message: tip,
          child: InkWell(
            onTap: on,
            borderRadius: BorderRadius.circular(40),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primary
                      ? null
                      : Color.alphaBlend(ac.withAlpha(30), Colors.white),
                  gradient: primary
                      ? LinearGradient(colors: [ac, ac.withAlpha(190)])
                      : null),
              child: Icon(ic,
                  size: 22,
                  color: on == null
                      ? _line
                      : (primary ? Colors.white : ac)),
            ),
          ),
        ),
      );

  Widget _header() {
    ZTheme.ensureLoaded();
    return ValueListenableBuilder<Color>(
        valueListenable: ZTheme.accent,
        builder: (_, ac, __) => _headerBody(ac));
  }

  Widget _headerBody(Color ac) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 2),
        child: Row(children: [
          IconButton(
              tooltip: tr('History', 'Historia'),
              onPressed: busy ? null : _openHistory,
              icon: Icon(Icons.history_rounded,
                  size: 26, color: busy ? _line : _tieInk)),
          Expanded(
              child: Center(
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
            const _GemStar(size: 20),
            const SizedBox(width: 8),
            Text(ZaCfg.t('title', 'HaSwa AI', 'HaSwa AI'),
                style: GoogleFonts.sourceSerif4(fontSize: 20, color: _tieInk)),
          ]))),
          IconButton(
              tooltip: tr('New chat', 'Mazungumzo mapya'),
              onPressed: busy ? null : _newChat,
              icon: Icon(Icons.add_comment_outlined,
                  size: 25, color: busy ? _line : _tieInk)),
        ]),
      );

  Widget _empty() {
    final first = name.trim().isEmpty
        ? tr('friend', 'rafiki')
        : name.trim().split(' ').first;
    final g = tr(ZaCfg.s('greet_en', "What's the vibe, {name}?"),
            ZaCfg.s('greet_sw', 'Vipi leo, {name}?'))
        .replaceAll('{name}', first);
    final chips = ZaCfg.chips();
    const icons = [
      Icons.lightbulb_outline_rounded,
      Icons.quiz_outlined,
      Icons.calculate_outlined,
      Icons.menu_book_rounded,
      Icons.science_outlined,
    ];
    return ValueListenableBuilder<Color>(
      valueListenable: ZTheme.accent,
      builder: (_, ac, __) => ListView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        children: [
          const SizedBox(height: 40),
          const _GemStar(size: 30),
          const SizedBox(height: 14),
          Text(g,
              style: GoogleFonts.sourceSerif4(
                  fontSize: 31, height: 1.2, color: _tieInk)),
          const SizedBox(height: 6),
          Text(ZaCfg.t('greet_sub', 'How can I help you today?', 'Naweza kukusaidiaje leo?'),
              style: GoogleFonts.sourceSerif4(fontSize: 22, color: _tieMute)),
          const SizedBox(height: 36),
          for (var i = 0; i < chips.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: (busy || loading)
                  ? null
                  : () => _ask(tr(chips[i]['en']!, chips[i]['sw']!)),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 16),
                child: Row(children: [
                  ZaIco(const ['bulb', 'quiz', 'calc'][i % 3], color: ac, size: 24),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Text(tr(chips[i]['en']!, chips[i]['sw']!),
                          style: _zp(16, w: FontWeight.w500, c: _navy))),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyOld() => ValueListenableBuilder<Color>(
      valueListenable: ZTheme.accent, builder: (_, ac, __) => _emptyBody(ac));

  Widget _emptyBody(Color ac) {
    final ex = <List<Object>>[
      [Icons.eco_rounded, 'What is photosynthesis?'],
      [Icons.biotech_rounded, 'Seli ni nini?'],
      [Icons.science_rounded, 'What is an atom?'],
      [Icons.favorite_rounded, 'Eleza mzunguko wa damu'],
    ];
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
        children: [
          Center(
              child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [ac, ac.withAlpha(190)])),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 50),
          )),
          const SizedBox(height: 20),
          Text(
              name.isEmpty
                  ? tr('How can I help you today?', 'Nikusaidie nini leo?')
                  : tr('Hi $name, how can I help you today?',
                      'Habari $name, nikusaidie nini leo?'),
              textAlign: TextAlign.center,
              style: _zp(23, w: FontWeight.w700, h: 1.25)),
          const SizedBox(height: 8),
          Text(
              tr('Ask me about any school subject, your lessons or any question you have. English or Kiswahili.',
                  'Niulize kuhusu somo lolote, masomo yako au swali lolote ulilonalo. Kiingereza au Kiswahili.'),
              textAlign: TextAlign.center,
              style: _zp(14.5, w: FontWeight.w400, c: _tieMute, h: 1.45)),
          const SizedBox(height: 26),
          Text(tr('Try asking', 'Jaribu kuuliza'),
              style: _zp(14, c: _tieMute)),
          const SizedBox(height: 10),
          for (final e in ex)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => _ask(e[1] as String),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFFE8EEF5)),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x14000000),
                            blurRadius: 14,
                            offset: Offset(0, 5))
                      ]),
                  child: Row(children: [
                    Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                            color: Color.alphaBlend(
                                ac.withAlpha(30), Colors.white),
                            borderRadius: BorderRadius.circular(14)),
                        child: Icon(e[0] as IconData, color: ac, size: 24)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text(e[1] as String,
                            style: _zp(14.5))),
                    const Icon(Icons.chevron_right_rounded,
                        color: Color(0xFF8A97A6)),
                  ]),
                ),
              ),
            ),
        ]);
  }

  Widget _thinking() => ZaThinking(
        step: step,
        sw: tr('a', 'b') == 'b',
        accent: ZTheme.accent.value,
        leading: const _GemStar(size: 26, spin: true),
      );

  Widget _bubbleMe(String t) => ValueListenableBuilder<Color>(
        valueListenable: ZTheme.accent,
        builder: (_, ac, __) => Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(top: 10, bottom: 8, left: 50),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(color: _gemBg, borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20), bottomLeft: Radius.circular(20), bottomRight: Radius.circular(6))), child: Text(t, style: _zp(15, w: FontWeight.w400, h: 1.4)),
          ),
        ),
      );

  Widget _bubbleErr(String t) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFFFF0F0),
            borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFE5484D)),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: _t(14.5, h: 1.35))),
        ]),
      );

  Widget _plusRow(BuildContext ctx, String ico, String t, String sub,
          Color ac, VoidCallback f) =>
      InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(ctx).pop();
          f();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Row(children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.alphaBlend(ac.withAlpha(28), Colors.white)),
              child: Center(child: ZaIco(ico, color: ac, size: 24)),
            ),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              Text(t, style: _zp(16, w: FontWeight.w600, c: _navy)),
              Text(sub, style: _zp(13, w: FontWeight.w400, c: _tieMute)),
            ])),
          ]),
        ),
      );

  void _plusMenu() {
    if (busy || loading) return;
    final ac = ZTheme.accent.value;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                    color: const Color(0xFFD9E2EC),
                    borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 14),
            _plusRow(ctx, 'camera', tr('Photo of a question', 'Picha ya swali'),
                tr('Take or choose a photo', 'Piga au chagua picha'), ac,
                () => _pickPhoto()),
            _plusRow(ctx, 'wave', tr('Live voice', 'Sauti ya Live'),
                tr('Talk to HaSwa AI', 'Zungumza na HaSwa AI'), ac,
                () => setState(() => _liveOn = true)),
            zaPlusRow(ctx, Icons.tune_rounded, tr('Style and language', 'Mtindo na lugha'),
                tr('Teacher, Friend, Short, Form 1...', 'Mwalimu, Rafiki, Mfupi, Kidato cha 1...'), ac,
                _pickStyle),
            zaPlusRow(ctx, Icons.quiz_outlined, tr('Quiz me', 'Nijaribu'),
                tr('Practice questions from your lessons', 'Maswali ya mazoezi kutoka masomoni'), ac,
                () => setState(() {
                      ctl.text = tr('Quiz me on ', 'Nijaribu kuhusu ');
                      ctl.selection = TextSelection.collapsed(offset: ctl.text.length);
                    })),
            zaPlusRow(ctx, Icons.bookmark_outline_rounded, tr('My flashcards', 'Kadi zangu'),
                tr('Answers you saved', 'Majibu uliyohifadhi'), ac,
                () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => ZaCardsScreen(sw: tr('a', 'b') == 'b', accent: ac)))),
          ]),
        ),
      ),
    );
  }

  Widget _input() => ValueListenableBuilder<Color>(
      valueListenable: ZTheme.accent, builder: (_, ac, __) => _inputBody(ac));

  Future<Map?> _liveAsk(String q) async {
    final n = msgs.length;
    await _ask(q);
    if (!mounted || msgs.length <= n || msgs.last.me) return null;
    return msgs.last.data;
  }

  Widget _inputBody(Color ac) => (_liveOn && !ZaCfg.on('live_full'))
      ? ZaLiveBar(
          onAsk: _liveAsk,
          onClose: () {
            if (mounted) setState(() => _liveOn = false);
          })
      : Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        color: Colors.white,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.fromLTRB(4, 4, 6, 4),
            decoration: BoxDecoration(
                color: _gemBg, borderRadius: BorderRadius.circular(30)),
            child: Row(children: [
              IconButton(
                onPressed: (busy || loading) ? null : _plusMenu,
                icon: Icon(Icons.add_rounded,
                    size: 28,
                    color: (busy || loading) ? _line : _tieInk),
              ),
              Expanded(
                child: TextField(
                  controller: ctl,
                  enabled: !busy && !loading,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 300,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _ask(),
                  style: _zp(16, w: FontWeight.w400),
                  decoration: InputDecoration(
                    counterText: '',
                    isDense: true,
                    hintText: ZaCfg.t('hint', 'Ask HaSwa AI', 'Muulize HaSwa AI'),
                    hintStyle: _zp(16, w: FontWeight.w400, c: _tieMute),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 12),
                  ),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: ctl,
                builder: (_, v, __) {
                  final has = v.text.trim().isNotEmpty;
                  final off = busy || loading;
                  return GestureDetector(
                    onTap: off
                        ? null
                        : (has
                            ? () => _ask()
                            : (ZaCfg.on('live')
                                ? () => setState(() => _liveOn = true)
                                : null)),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: off ? const Color(0xFFC9D1DA) : (has ? _tieInk : null),
                          gradient: (!off && !has)
                              ? const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF2F9BE8), Color(0xFF1FB5C9)])
                              : null),
                      child: has
                          ? const Icon(Icons.arrow_upward_rounded,
                              color: Colors.white, size: 24)
                          : const Icon(Icons.graphic_eq_rounded, color: Colors.white, size: 21),
                    ),
                  );
                },
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Text(
              ZaCfg.t('note', 'HaSwa AI is an AI and can make mistakes. Please research to be sure.',
                  'HaSwa AI ni AI na inaweza kukosea. Tafadhali tafiti ili uhakikishe.'),
              textAlign: TextAlign.center,
              style: _zp(11.5, w: FontWeight.w400, c: _tieMute)),
        ]),
      );

  void _pickStyle() => zaPickStyle(context,
      sw: tr('a', 'b') == 'b',
      accent: ZTheme.accent.value,
      guided: guided,
      onGuided: (v) {
        if (mounted) setState(() => guided = v);
      },
      onChanged: () {
        if (mounted) setState(() {});
      });

  Widget _styleChip() => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
          child: GestureDetector(
            onTap: _pickStyle,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
              decoration: BoxDecoration(
                  color: const Color(0xFFEEF3FB),
                  borderRadius: BorderRadius.circular(18)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.tune_rounded, size: 17, color: ZTheme.accent.value),
                const SizedBox(width: 6),
                Text(ZaStyles.label(tr('a', 'b') == 'b'),
                    style: _zp(12.5, w: FontWeight.w600, c: ZTheme.accent.value)),
              ]),
            ),
          ),
        ),
      );

  Widget _guidedChip() => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
          child: GestureDetector(
            onTap: () => setState(() => guided = false),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
              decoration: BoxDecoration(
                  color: const Color(0xFFEEF3FB),
                  borderRadius: BorderRadius.circular(18)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.menu_book_outlined, size: 17, color: ZTheme.accent.value),
                const SizedBox(width: 6),
                Text(tr('Guided learning', 'Hatua kwa hatua'),
                    style: _zp(12.5, w: FontWeight.w600, c: ZTheme.accent.value)),
                const SizedBox(width: 6),
                Icon(Icons.close, size: 15, color: _tieMute),
              ]),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom > 0;
    final items = <Widget>[];
    for (var mi = 0; mi < msgs.length; mi++) {
      final m = msgs[mi];
      if (m.me) {
        items.add(m.photo
            ? Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Padding(
                    padding: const EdgeInsets.only(right: 16, top: 6),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.photo_camera_outlined, size: 15, color: _tieMute),
                      const SizedBox(width: 4),
                      Text(tr('Photo', 'Picha'),
                          style: _zp(11.5, w: FontWeight.w500, c: _tieMute)),
                    ])),
                _bubbleMe(m.text),
              ])
            : _bubbleMe(m.text));
      } else if (m.data != null) {
        final lastQ = mi > 0 && msgs[mi - 1].me ? msgs[mi - 1].text : '';
        final canRegen =
            mi == msgs.length - 1 && !busy && lastQ.isNotEmpty && !(mi > 0 && msgs[mi - 1].photo);
        items.add(Container(
            key: m.key,
            child: _Answer(m.data!, onRegen: canRegen ? _regen : null)));
      } else {
        items.add(_bubbleErr(m.text));
      }
    }
    if (busy) items.add(_thinking());
    return WillPopScope(
      onWillPop: () async {
        if (_liveOn) {
          setState(() => _liveOn = false);
          return false;
        }
        return true;
      },
      child: Scaffold(
      backgroundColor: _paper,
      body: Stack(fit: StackFit.expand, children: [
      SafeArea(
        bottom: false,
        child: Column(children: [
          _header(),
          if (guided) _guidedChip(),
          if (ZaStyles.custom) _styleChip(),
          Expanded(
              child: loading
                  ? Center(
                      child: CircularProgressIndicator(color: ZTheme.accent.value))
                  : (msgs.isEmpty && !busy
                      ? _empty()
                      : ListView(
                          controller: sc,
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                          children: items))),
          _input(),
        ]),
      ),
      if (_liveOn && ZaCfg.on('live_full'))
        Positioned.fill(
            child: ZaLiveSheet(
                onAsk: _liveAsk,
                onClose: () {
                  if (mounted) setState(() => _liveOn = false);
                })),
      ]),
      bottomNavigationBar:
          (kb || _liveOn) ? null : const ZingBottomBar(current: 1),
    ));
  }
}

// ---------- history screen ----------
class _HistoryScreen extends StatefulWidget {
  final String? currentId;
  const _HistoryScreen({this.currentId});
  @override
  State<_HistoryScreen> createState() => _HistoryState();
}

class _HistoryState extends State<_HistoryScreen> {
  List<Map> chats = [];
  bool loading = true;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      failed = false;
    });
    Map d;
    try {
      d = await Api.post('/api/za.php', {'a': 'list'});
    } catch (_) {
      d = {};
    }
    if (!mounted) return;
    if (d['ok'] != true) {
      setState(() {
        loading = false;
        failed = true;
      });
      return;
    }
    setState(() {
      chats = _l(d['chats']);
      loading = false;
    });
  }

  Future<bool> _confirm(String title, String body) async {
    final r = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text(title, style: _t(18, w: FontWeight.w900)),
              content: Text(body, style: _t(14.5)),
              actions: [
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: Text(tr('Cancel', 'Ghairi'))),
                TextButton(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    child: Text(tr('Delete', 'Futa'),
                        style: const TextStyle(color: Color(0xFFE5484D)))),
              ],
            ));
    return r == true;
  }

  Future<void> _delete(Map ch) async {
    final id = _s(ch['id']);
    final ok = await _confirm(
        tr('Delete this chat?', 'Futa mazungumzo haya?'),
        tr('It will be removed from your history.',
            'Yataondolewa kwenye historia yako.'));
    if (!ok) return;
    try {
      await Api.post('/api/za.php', {'a': 'delete', 'id': id});
    } catch (_) {}
    _Hist.deleted.add(id);
    if (mounted) setState(() => chats.removeWhere((c) => _s(c['id']) == id));
  }

  Future<void> _clearAll() async {
    if (chats.isEmpty) return;
    final ok = await _confirm(
        tr('Delete all history?', 'Futa historia yote?'),
        tr('All your HaSwa AI chats will be removed.',
            'Mazungumzo yako yote ya HaSwa AI yataondolewa.'));
    if (!ok) return;
    try {
      await Api.post('/api/za.php', {'a': 'clear'});
    } catch (_) {}
    for (final c in chats) {
      _Hist.deleted.add(_s(c['id']));
    }
    if (mounted) setState(() => chats = []);
  }

  Widget _body() {
    if (loading) {
      return Center(child: CircularProgressIndicator(color: ZTheme.accent.value));
    }
    if (failed) {
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(tr('Could not load history.', 'Imeshindwa kupakia historia.'),
            style: _t(15)),
        TextButton(onPressed: _load, child: Text(tr('Try again', 'Jaribu tena'))),
      ]));
    }
    if (chats.isEmpty) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(30),
              child: Text(
                  tr('No chats yet. Ask HaSwa AI something and it will show up here.',
                      'Bado hakuna mazungumzo. Muulize HaSwa AI kitu nayo itaonekana hapa.'),
                  textAlign: TextAlign.center,
                  style: _t(15, c: _grey, h: 1.4))));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: chats.length,
      itemBuilder: (ctx, i) {
        final c = chats[i];
        final cur = _s(c['id']) == widget.currentId;
        return GestureDetector(
          onTap: () => Navigator.of(ctx).pop(_s(c['id'])),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            decoration: BoxDecoration(
                color: cur ? const Color(0xFFF3E9FD) : Colors.white,
                border: Border.all(color: cur ? ZTheme.accent.value : _line, width: 2),
                borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Icon(Icons.chat_bubble_outline_rounded,
                  color: ZTheme.accent.value, size: 22),
              const SizedBox(width: 12),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(_s(c['title']),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _t(15, w: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(_when(c['ts']), style: _t(12, c: _grey)),
                  ])),
              IconButton(
                  onPressed: () => _delete(c),
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: _grey, size: 22)),
            ]),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _paper,
        appBar: AppBar(
          backgroundColor: _paper,
          elevation: 0,
          iconTheme: const IconThemeData(color: _navy),
          title: Text(tr('History', 'Historia'),
              style: _t(20, w: FontWeight.w900)),
          actions: [
            IconButton(
                tooltip: tr('Delete all', 'Futa zote'),
                onPressed: _clearAll,
                icon: const Icon(Icons.delete_sweep_rounded)),
          ],
        ),
        body: _body(),
      );
}

// ---------- one answer ----------
class _Answer extends StatelessWidget {
  final Map d;
  final VoidCallback? onRegen;
  const _Answer(this.d, {this.onRegen});

  Future<void> _openLesson(BuildContext c, String sub, String id) async {
    if (sub.isEmpty || id.isEmpty) return;
    final nav = Navigator.of(c);
    final r =
        await Api.get('/api/lessontopic.php?l=${Uri.encodeComponent(id)}');
    if (r['ok'] == true && r['topic'] is Map) {
      final t = r['topic'] as Map;
      nav.push(MaterialPageRoute<void>(
          builder: (_) => TopicScreen(
              id: (t['id'] as num).toInt(),
              subjectName: '${t['subject_name'] ?? ''}',
              title: '${t['title'] ?? ''}',
              lessonId: id)));
      return;
    }
    nav.push(MaterialPageRoute<void>(
        builder: (_) => LessonScreen(subject: sub, lessonId: id)));
  }

  String _subjectOf(String id) {
    for (final l in _l(d['lessons'])) {
      if (_s(l['id']) == id) return _s(l['subject']);
    }
    return '';
  }

  void _srcTap(BuildContext c, Map s) {
    final lesson = _s(s['lesson']), sub = _s(s['subject']), url = _s(s['url']);
    if (lesson.isNotEmpty && sub.isNotEmpty) {
      _openLesson(c, sub, lesson);
    } else if (url.isNotEmpty) {
      _open(c, url);
    }
  }

  Widget _card({required Widget child, Color? bg}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: bg ?? Colors.white,
            border: Border.all(color: _line, width: 2),
            borderRadius: BorderRadius.circular(16)),
        child: child,
      );

  Widget _partCard(Map p) {
    final k = _s(p['kind']);
    return _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(_icon(k), size: 18, color: _color(k)),
        const SizedBox(width: 6),
        Text(_label(k), style: _t(12.5, w: FontWeight.w800, c: _color(k))),
      ]),
      const SizedBox(height: 8),
      Text(_s(p['text']), style: _t(15.5, h: 1.45)),
    ]));
  }

  Widget _diagram(BuildContext c) {
    final dg = d['diagram'];
    if (dg is! Map || _s(dg['svg']).isEmpty) return const SizedBox.shrink();
    final id = _s(dg['lesson']);
    final sub = _subjectOf(id);
    return _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.schema_rounded, size: 18, color: Color(0xFF08C49A)),
        const SizedBox(width: 6),
        Expanded(
            child: Text(_s(dg['title']),
                style: _t(14, w: FontWeight.w800),
                maxLines: 2,
                overflow: TextOverflow.ellipsis)),
      ]),
      const SizedBox(height: 10),
      SizedBox(
          height: 210,
          width: double.infinity,
          child: SvgPicture.string(_s(dg['svg']), fit: BoxFit.contain)),
      if (sub.isNotEmpty) ...[
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _openLesson(c, sub, id),
            icon: const Icon(Icons.menu_book_rounded, size: 20),
            label: Text(tr('Open lesson', 'Fungua somo'),
                style: _t(15, w: FontWeight.w900, c: Colors.white)),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF08C49A),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14))),
          ),
        ),
      ],
    ]));
  }

  Widget _images(BuildContext c) {
    final imgs = _l(d['images']);
    if (imgs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.photo_library_rounded,
              size: 18, color: Color(0xFFFFB020)),
          const SizedBox(width: 6),
          Text(tr('Pictures', 'Picha'), style: _t(13, w: FontWeight.w800)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  tr('Tap a picture for credit and license',
                      'Gusa picha kuona mwandishi na leseni'),
                  style: _t(11.5, c: _grey),
                  overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 170,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: imgs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final m = imgs[i];
              final w = (m['w'] is num) ? (m['w'] as num) : 500;
              final h = (m['h'] is num && (m['h'] as num) > 0)
                  ? (m['h'] as num)
                  : 375;
              final ar = (w / h).clamp(0.7, 1.7).toDouble();
              return GestureDetector(
                onTap: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => _Viewer(imgs, i))),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(_s(m['src']),
                      headers: _imgHeaders,
                      height: 170,
                      width: 170 * ar,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                          width: 170,
                          height: 170,
                          color: const Color(0xFFF0F0F0),
                          child: const Icon(Icons.broken_image_outlined,
                              color: _grey)),
                      loadingBuilder: (_, child, p) => p == null
                          ? child
                          : Container(
                              width: 170,
                              height: 170,
                              color: const Color(0xFFF0F0F0))),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _lessons(BuildContext c) {
    final ls =
        _l(d['lessons']).where((l) => _s(l['subject']).isNotEmpty).toList();
    if (ls.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Related lessons', 'Masomo yanayohusiana'),
            style: _t(13, w: FontWeight.w800)),
        const SizedBox(height: 6),
        for (final l in ls)
          GestureDetector(
            onTap: () => _openLesson(c, _s(l['subject']), _s(l['id'])),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: l['strong'] == true
                      ? const Color(0xFFE6F8F2)
                      : Colors.white,
                  border: Border.all(
                      color: l['strong'] == true
                          ? const Color(0xFF08C49A)
                          : _line,
                      width: 2),
                  borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const Icon(Icons.menu_book_rounded,
                    color: Color(0xFF08C49A), size: 22),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(_s(l['title']),
                          style: _t(14.5, w: FontWeight.w800),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      if (_s(l['subjectName']).isNotEmpty)
                        Text(_s(l['subjectName']), style: _t(12, c: _grey)),
                    ])),
                const Icon(Icons.chevron_right_rounded, color: _grey),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _related(BuildContext c) {
    final rs = _l(d['related']);
    if (rs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.search_rounded, size: 18, color: Color(0xFFE5484D)),
          const SizedBox(width: 6),
          Text(tr('More from DuckDuckGo', 'Zaidi kutoka DuckDuckGo'),
              style: _t(13, w: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        for (final r in rs)
          GestureDetector(
            onTap: () => _open(c, _s(r['url'])),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: _line, width: 2),
                  borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                Expanded(
                    child: Text(_s(r['text']),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: _t(14, h: 1.35))),
                const SizedBox(width: 8),
                const Icon(Icons.open_in_new_rounded, color: _grey, size: 20),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _ddgButton(BuildContext c) {
    final u = _s(d['ddg_link']);
    if (u.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          onPressed: () => _open(c, u),
          icon: const Icon(Icons.search_rounded,
              size: 20, color: Color(0xFFE5484D)),
          label: Text(
              tr('Search more on DuckDuckGo', 'Tafuta zaidi kwenye DuckDuckGo'),
              style: _t(14.5, w: FontWeight.w800)),
          style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _line, width: 2),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
        ),
      ),
    );
  }

  Widget _sources(BuildContext c) {
    final ss = _l(d['sources']);
    if (ss.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Sources', 'Vyanzo'), style: _t(13, w: FontWeight.w800)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in ss)
            GestureDetector(
              onTap: () => _srcTap(c, s),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 230),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                    color: _color(_s(s['kind'])).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_icon(_s(s['kind'])),
                      size: 16, color: _color(_s(s['kind']))),
                  const SizedBox(width: 6),
                  Flexible(
                      child: Text(_s(s['name']),
                          style: _t(12.5, w: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis)),
                ]),
              ),
            ),
        ]),
      ]),
    );
  }

  Widget _trace(BuildContext c) {
    final tr0 = d['trace'];
    if (tr0 is! List || tr0.isEmpty) return const SizedBox.shrink();
    final ms =
        d['ms'] is num ? ((d['ms'] as num) / 1000).toStringAsFixed(1) : '';
    return Theme(
      data: Theme.of(c).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Text(
            tr('How HaSwa AI found this', 'HaSwa AI ilivyopata jibu hili') +
                (ms.isEmpty ? '' : '  ·  ${ms}s'),
            style: _t(12.5, w: FontWeight.w700, c: _grey)),
        children: [
          for (final x in tr0)
            Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_rounded,
                              size: 15, color: Color(0xFF08C49A)),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Text(_s(x), style: _t(12.5, c: _grey))),
                        ]))),
        ],
      ),
    );
  }

  String _short(String k) {
    switch (k) {
      case 'wiki':
        return 'Wikipedia';
      case 'zing':
        return 'Zing';
      case 'ddg':
        return 'DuckDuckGo';
      default:
        return 'HaSwa AI';
    }
  }

  void _sheet(BuildContext c) {
    final ss = _l(d['sources']);
    showModalBottomSheet<void>(
      context: c,
      isScrollControlled: true,
      backgroundColor: _paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            children: [
              Text(tr('Sources', 'Vyanzo'),
                  style: _t(18, w: FontWeight.w900)),
              const SizedBox(height: 10),
              for (final s in ss)
                GestureDetector(
                  onTap: () {
                    Navigator.of(ctx).pop();
                    _srcTap(c, s);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: _color(_s(s['kind'])).withOpacity(0.08),
                        borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      Icon(_icon(_s(s['kind'])),
                          color: _color(_s(s['kind'])), size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(_s(s['name']),
                              style: _t(14.5, w: FontWeight.w700),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis)),
                      const Icon(Icons.chevron_right_rounded, color: _grey),
                    ]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(BuildContext c) {
    final ss = _l(d['sources']);
    if (ss.isEmpty) return const SizedBox.shrink();
    Map first = ss.first;
    for (final s in ss) {
      if (_s(s['kind']) == 'wiki') {
        first = s;
        break;
      }
    }
    final more = ss.length - 1;
    final k = _s(first['kind']);
    return GestureDetector(
      onTap: () => _sheet(c),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
            color: const Color(0xFFE8F0FE),
            borderRadius: BorderRadius.circular(16)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(_icon(k), size: 16, color: _color(k)),
          const SizedBox(width: 5),
          Text(_short(k), style: _t(13, w: FontWeight.w700)),
          if (more > 0) Text('  +$more', style: _t(13, c: _grey)),
        ]),
      ),
    );
  }

  Widget _paragraph(BuildContext c) {
    final segs = _l(d['segments']);
    if (segs.isEmpty) {
      return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final p in _l(d['parts'])) _partCard(p)]);
    }
    final spans = <InlineSpan>[];
    for (var i = 0; i < segs.length; i++) {
      final hl = segs[i]['hl'] == true;
      spans.add(TextSpan(
          text: _s(segs[i]['text']) + ' ',
          style: hl
              ? const TextStyle(backgroundColor: Color(0xFFD3E3FD))
              : null));
    }
    spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.middle, child: _pill(c)));
    return Padding(
        padding: const EdgeInsets.only(bottom: 14, top: 4),
        child: Text.rich(TextSpan(
            style: _t(17, w: FontWeight.w500, h: 1.65), children: spans)));
  }


  TextStyle _serif() => GoogleFonts.sourceSerif4(
      fontSize: 17, fontWeight: FontWeight.w400, color: _tieInk, height: 1.6);

  Widget _md(String t) {
    if (t.trim().isEmpty) return const SizedBox.shrink();
    return ZaStream(
        text: t.trim(),
        builder: (shown) => GptMarkdown(
              shown,
              style: _serif(),
              codeBuilder: (ctx, name, code, closed) => ZaBlock(
                  name: name,
                  code: code,
                  fallback: ZaCodeCard(name: name, code: code)),
            ));
  }

  // One picture placed inside the answer, right after the first paragraph.
  Widget _inlineImage(BuildContext c) {
    final imgs = _l(d['images']);
    if (imgs.isEmpty) return const SizedBox.shrink();
    final m = imgs.first;
    final w = (m['w'] is num && (m['w'] as num) > 0) ? (m['w'] as num) : 500;
    final h = (m['h'] is num && (m['h'] as num) > 0) ? (m['h'] as num) : 375;
    final ar = (w / h).clamp(1.0, 1.8).toDouble();
    final cap = _s(m['alt']).isNotEmpty ? _s(m['alt']) : _s(m['title']);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onTap: () => Navigator.of(c).push(MaterialPageRoute<void>(
              fullscreenDialog: true, builder: (_) => _Viewer(imgs, 0))),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: ar,
              child: Image.network(_s(m['src']),
                  headers: _imgHeaders,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                      color: const Color(0xFFF0F0F0),
                      child: const Icon(Icons.broken_image_outlined,
                          color: _grey)),
                  loadingBuilder: (_, child, p) => p == null
                      ? child
                      : Container(color: const Color(0xFFF0F0F0))),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
            cap.isNotEmpty
                ? cap
                : tr('Tap the picture for credit and license',
                    'Gusa picha kuona mwandishi na leseni'),
            style: _zp(12.5, w: FontWeight.w400, c: _tieMute),
            maxLines: 2,
            overflow: TextOverflow.ellipsis),
      ]),
    );
  }

  // "From Zing" lesson pills (no Wikipedia / DuckDuckGo).
  Widget _fromRow(BuildContext c) => const SizedBox.shrink();

  // ignore: unused_element
  Widget _fromRowOld(BuildContext c) {
    final ss = _l(d['sources']).where((s) => _s(s['kind']) == 'zing').toList();
    if (ss.isEmpty) return const SizedBox.shrink();
    final shown = ss.take(2).toList();
    final more = ss.length - shown.length;
    Widget pill(String label, VoidCallback on) => GestureDetector(
        onTap: on,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40, maxWidth: 220),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
              color: const Color(0xFFE3F5F0),
              borderRadius: BorderRadius.circular(22)),
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _zp(13, c: const Color(0xFF0B6B57))),
        ));
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(tr('From Zing', 'Kutoka Zing'),
                style: _zp(12.5, w: FontWeight.w400, c: _tieMute)),
            for (final s in shown) pill(_s(s['name']), () => _srcTap(c, s)),
            if (more > 0) pill('+$more', () => _sheet(c)),
          ]),
    );
  }

  Widget _aiBody(BuildContext c) {
    final ps = _l(d['parts']);
    final txt = ps.isEmpty ? '' : _s(ps.first['text']).trim();
    if (txt.isEmpty) return _paragraph(c);
    var cut = txt.indexOf('\n\n');
    if (cut > 0 && txt.substring(0, cut).split('```').length % 2 == 0) {
      cut = -1; // do not split inside a code block
    }
    final first = cut <= 0 ? txt : txt.substring(0, cut);
    final rest = cut <= 0 ? '' : txt.substring(cut + 2);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
            padding: EdgeInsets.only(bottom: 8), child: _GemStar(size: 22)),
        _md(first),
        _inlineImage(c),
        _md(rest),
        const SizedBox(height: 4),
        ZaAnswerActions(text: txt, onRegen: onRegen, q: _s(d['q'])),
        _fromRow(c),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ps = _l(d['parts']);
    final hasTxt = _s(d['mode']) == 'ai' &&
        ps.isNotEmpty &&
        _s(ps.first['text']).trim().isNotEmpty;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      hasTxt ? ZaReveal(child: _aiBody(context)) : _paragraph(context),
      if (!hasTxt) _images(context),
      if (_s(d['mode']) == 'quiz' && d['quiz'] is Map)
        ZaQuiz(
            data: d['quiz'] as Map,
            sw: tr('a', 'b') == 'b',
            accent: ZTheme.accent.value),
      _diagram(context),
      const SizedBox(height: 14),
    ]);
  }
}

// ---------- full-screen picture viewer ----------
class _Viewer extends StatefulWidget {
  final List<Map> imgs;
  final int start;
  const _Viewer(this.imgs, this.start);
  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final PageController pc = PageController(initialPage: widget.start);
  late int idx = widget.start;

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.imgs[idx];
    final credit = _s(m['credit']), lic = _s(m['license']);
    final line = [credit, lic].where((e) => e.isNotEmpty).join('  ·  ');
    final page = _s(m['page']);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: pc,
          itemCount: widget.imgs.length,
          onPageChanged: (i) => setState(() => idx = i),
          itemBuilder: (_, i) => InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            child: Center(
              child: Image.network(_s(widget.imgs[i]['src']),
                  headers: _imgHeaders,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 60),
                  loadingBuilder: (_, child, p) => p == null
                      ? child
                      : const CircularProgressIndicator(color: Colors.white)),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(children: [
              IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 30)),
              const Spacer(),
              Text('${idx + 1} / ${widget.imgs.length}',
                  style: _t(14, c: Colors.white70)),
              const SizedBox(width: 12),
            ]),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(
                18, 30, 18, 16 + MediaQuery.of(context).padding.bottom),
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xDD000000)])),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_s(m['title']),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _t(16, w: FontWeight.w800, c: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                      line.isEmpty
                          ? tr('Source: Wikimedia', 'Chanzo: Wikimedia')
                          : tr('Credit: ', 'Mwandishi: ') + line,
                      style: _t(12.5, c: Colors.white70)),
                  if (page.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft),
                      onPressed: () => _open(context, page),
                      icon: const Icon(Icons.open_in_new_rounded,
                          size: 18, color: Colors.white70),
                      label: Text(
                          tr('Open source page', 'Fungua ukurasa wa chanzo'),
                          style: _t(12.5, c: Colors.white70)),
                    ),
                ]),
          ),
        ),
      ]),
    );
  }
}


class ZaCodeCard extends StatefulWidget {
  final String name;
  final String code;
  const ZaCodeCard({super.key, required this.name, required this.code});
  @override
  State<ZaCodeCard> createState() => _ZaCodeCardState();
}

class _ZaCodeCardState extends State<ZaCodeCard> {
  bool copied = false;
  @override
  Widget build(BuildContext context) {
    final lang = widget.name.trim().isEmpty ? 'code' : widget.name.trim();
    const soft = Color(0xFFB9B9D0);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          color: const Color(0xFF1E1E2E),
          borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: const Color(0xFF2A2A3C),
          padding: const EdgeInsets.fromLTRB(14, 2, 6, 2),
          child: Row(children: [
            Expanded(
                child: Text(lang,
                    style: const TextStyle(
                        color: soft,
                        fontSize: 13,
                        fontWeight: FontWeight.w700))),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: widget.code));
                if (!mounted) return;
                setState(() => copied = true);
                await Future.delayed(const Duration(seconds: 2));
                if (mounted) setState(() => copied = false);
              },
              icon: Icon(copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 18,
                  color: copied ? const Color(0xFF58D68D) : soft),
              label: Text(copied ? 'Copied' : 'Copy',
                  style: TextStyle(
                      color: copied ? const Color(0xFF58D68D) : soft,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.all(14),
          child: SelectableText(widget.code.trimRight(),
              style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13.5,
                  height: 1.5,
                  color: Color(0xFFE6E6F0))),
        ),
      ]),
    );
  }
}


class ZaAnswerActions extends StatefulWidget {
  final String text;
  final VoidCallback? onRegen;
  final String q;
  const ZaAnswerActions(
      {super.key, required this.text, this.onRegen, this.q = ''});
  @override
  State<ZaAnswerActions> createState() => _ZaAnswerActionsState();
}

class _ZaAnswerActionsState extends State<ZaAnswerActions> {
  bool copied = false, reading = false;
  int vote = 0;

  String _plain(String t) => t
      .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
      .replaceAll(RegExp(r'[*#`_>|]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static final AudioPlayer _own = AudioPlayer();
  static final FlutterTts _ptts = FlutterTts()..awaitSpeakCompletion(true);
  int _run = 0;

  Future<void> _read() async {
    final my = ++_run;
    if (reading) {
      setState(() => reading = false);
      await _own.stop();
      await _ptts.stop();
      return;
    }
    setState(() => reading = true);
    final text = _plain(widget.text);
    final sw = RegExp(r'\b(ni|ya|wa|kwa|na|katika)\b', caseSensitive: false)
            .allMatches(text)
            .length >=
        2;
    var spoke = false;
    try {
      final own = ZaCfg.on('voice.own');
      for (final part in text.split(RegExp(r'(?<=[.!?])\s+'))) {
        final wav = own ? await MyVoice.synth(part, sw ? 'sw' : 'en') : null;
        if (!mounted || my != _run) return;
        if (wav == null) {
          if (!ZaCfg.on('voice.fallback')) break;
          spoke = true;
          await _ptts.setLanguage(sw ? 'sw-TZ' : 'en-GB');
          await _ptts.speak(part);
          if (!mounted || my != _run) return;
          continue;
        }
        spoke = true;
        final done = _own.onPlayerComplete.first;
        await _own.play(BytesSource(wav));
        await done.timeout(const Duration(seconds: 60), onTimeout: () {});
        if (!mounted || my != _run) return;
      }
    } catch (_) {}
    if (!mounted || my != _run) return;
    setState(() => reading = false);
    if (!spoke) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('HaSwa voice is not ready for this yet.',
              'Sauti ya HaSwa bado haijawa tayari kwa hili.'))));
    }
  }

  @override
  void dispose() {
    if (reading) _own.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const grey = Color(0xFF5F6368);
    const green = Color(0xFF2E9E5B);
    final on = ZTheme.accent.value;
    Widget btn(IconData i, Color c, VoidCallback f, String tip) => IconButton(
        tooltip: tip,
        onPressed: f,
        icon: Icon(i, size: 21, color: c),
        visualDensity: VisualDensity.compact,
        splashRadius: 20);
    return Row(children: [
      btn(vote == 1 ? Icons.thumb_up_alt_rounded : Icons.thumb_up_off_alt,
          vote == 1 ? on : grey, () => setState(() => vote = vote == 1 ? 0 : 1),
          tr('Good answer', 'Jibu zuri')),
      btn(vote == -1 ? Icons.thumb_down_alt_rounded : Icons.thumb_down_off_alt,
          vote == -1 ? on : grey,
          () => setState(() => vote = vote == -1 ? 0 : -1),
          tr('Bad answer', 'Jibu baya')),
          btn(Icons.flag_outlined, grey,
              () => showReportSheet(context, question: widget.q, answer: _plain(widget.text)),
              tr('Report answer', 'Ripoti jibu')),
      if (widget.onRegen != null)
        btn(Icons.refresh_rounded, grey, widget.onRegen!,
            tr('Try again', 'Jaribu tena')),
      if (ZaCfg.on('read_aloud'))
      btn(reading ? Icons.stop_circle_outlined : Icons.volume_up_outlined,
          reading ? on : grey, _read, tr('Read aloud', 'Soma kwa sauti')),
      btn(Icons.bookmark_add_outlined, grey, () async {
        final body = _plain(widget.text);
        final front = widget.q.trim().isNotEmpty ? widget.q.trim() : body.split('. ').first;
        final ok = await ZaCards.add(front, body);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(ok
                ? tr('Saved to your flashcards.', 'Imehifadhiwa kwenye kadi zako.')
                : tr('Already saved.', 'Tayari imehifadhiwa.'))));
      }, tr('Save as flashcard', 'Hifadhi kama kadi')),
      btn(Icons.ios_share_rounded, grey,
          () => Share.share(widget.text), tr('Share', 'Shiriki')),
      btn(copied ? Icons.check_rounded : Icons.copy_rounded,
          copied ? green : grey, () async {
        await Clipboard.setData(ClipboardData(text: widget.text));
        if (!mounted) return;
        setState(() => copied = true);
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) setState(() => copied = false);
      }, tr('Copy', 'Nakili')),
    ]);
  }
}
