// HaSwa AI extras: answer styles, thinking animation, quiz card, flashcards.
// New file. Nothing here depends on private names from za.dart.
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

const Color _xInk = Color(0xFF1B2A41);
const Color _xMute = Color(0xFF6B7785);
const Color _xLine = Color(0xFFE3E8EF);
const Color _xGreen = Color(0xFF2E9E5B);
const Color _xRed = Color(0xFFD64545);

TextStyle _xp(double s,
        {FontWeight w = FontWeight.w600, Color c = _xInk, double? h}) =>
    GoogleFonts.inter(fontSize: s, fontWeight: w, color: c, height: h);

String _xs(dynamic x) => (x ?? '').toString();

// ---------------------------------------------------------------- styles

class ZaStyle {
  final String id, en, sw, den, dsw;
  const ZaStyle(this.id, this.en, this.sw, this.den, this.dsw);
  String name(bool isSw) => isSw ? sw : en;
  String desc(bool isSw) => isSw ? dsw : den;
  static ZaStyle fromMap(Map m) {
    final en = _xs(m['en']);
    final den = _xs(m['den']);
    return ZaStyle(_xs(m['id']), en, _xs(m['sw']).isEmpty ? en : _xs(m['sw']),
        den, _xs(m['dsw']).isEmpty ? den : _xs(m['dsw']));
  }
}

const List<ZaStyle> _defStyles = [
  ZaStyle('auto', 'Auto', 'Kawaida', 'HaSwa AI picks the best way to explain.',
      'HaSwa AI huchagua njia bora ya kuelezea.'),
  ZaStyle('teacher', 'Teacher', 'Mwalimu', 'Step by step, with an example.',
      'Hatua kwa hatua, pamoja na mfano.'),
  ZaStyle('friend', 'Friend', 'Rafiki', 'Casual, short and friendly.',
      'Ya kawaida, fupi na ya kirafiki.'),
  ZaStyle('short', 'Short', 'Mfupi', 'Two sentences at most.',
      'Sentensi mbili tu.'),
  ZaStyle('form1', 'Form 1', 'Kidato cha 1', 'Very simple words.',
      'Maneno rahisi sana.'),
  ZaStyle('form4', 'Form 4', 'Kidato cha 4', 'More depth, exam wording.',
      'Kina zaidi, lugha ya mtihani.'),
];

const List<ZaStyle> _defLangs = [
  ZaStyle('auto', 'Same as my question', 'Kama swali langu',
      'Answers in the language you ask in.', 'Hujibu kwa lugha uliyouliza.'),
  ZaStyle('sw', 'Kiswahili', 'Kiswahili', 'Always answer in Kiswahili.',
      'Jibu daima kwa Kiswahili.'),
  ZaStyle('en', 'English', 'English', 'Always answer in English.',
      'Jibu daima kwa English.'),
  ZaStyle('mix', 'Mixed', 'Mchanganyiko',
      'Kiswahili with the science words in English.',
      'Kiswahili, maneno ya kisayansi kwa English.'),
];

const List<List<String>> _defThinking = [
  ['Understanding your question', 'Naelewa swali lako'],
  ['Searching Zing lessons', 'Natafuta kwenye masomo ya Zing'],
  ['Reading Wikipedia', 'Nasoma Wikipedia'],
  ['Finding pictures', 'Natafuta picha'],
  ['Thinking it through', 'Naifikiria vizuri'],
  ['Writing your answer', 'Naandika jibu lako'],
];

class ZaStyles {
  static List<ZaStyle> styles = List<ZaStyle>.of(_defStyles);
  static List<ZaStyle> langs = List<ZaStyle>.of(_defLangs);
  static List<List<String>> thinking = List<List<String>>.of(_defThinking);
  static String style = 'auto';
  static String lang = 'auto';

  static Future<void> loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      style = p.getString('za_style') ?? 'auto';
      lang = p.getString('za_lang') ?? 'auto';
    } catch (_) {}
  }

  static Future<void> save() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('za_style', style);
      await p.setString('za_lang', lang);
    } catch (_) {}
  }

  /// Names, descriptions and thinking steps come from the server, so they can
  /// be changed without an app update. Built-in lists are the fallback.
  static Future<void> loadMeta() async {
    try {
      final d = await Api.post('/api/za.php', {'a': 'meta'});
      if (d['ok'] != true) return;
      final s = d['styles'];
      if (s is List) {
        final l = s
            .whereType<Map>()
            .map(ZaStyle.fromMap)
            .where((x) => x.id.isNotEmpty)
            .toList();
        if (l.isNotEmpty) styles = l;
      }
      final g = d['langs'];
      if (g is List) {
        final l = g
            .whereType<Map>()
            .map(ZaStyle.fromMap)
            .where((x) => x.id.isNotEmpty)
            .toList();
        if (l.isNotEmpty) langs = l;
      }
      final t = d['thinking'];
      if (t is List) {
        final l = <List<String>>[];
        for (final x in t) {
          if (x is Map && _xs(x['en']).isNotEmpty) {
            l.add([
              _xs(x['en']),
              _xs(x['sw']).isEmpty ? _xs(x['en']) : _xs(x['sw'])
            ]);
          }
        }
        if (l.length >= 2) thinking = l;
      }
    } catch (_) {}
  }

  static ZaStyle? find(List<ZaStyle> l, String id) {
    for (final x in l) {
      if (x.id == id) return x;
    }
    return null;
  }

  static bool get custom => style != 'auto' || lang != 'auto';

  /// Short text for the chip under the header, e.g. "Teacher · Kiswahili".
  static String label(bool sw) {
    final out = <String>[];
    final a = find(styles, style);
    if (style != 'auto' && a != null) out.add(a.name(sw));
    final b = find(langs, lang);
    if (lang != 'auto' && b != null) out.add(b.name(sw));
    return out.join(' · ');
  }
}

/// Bottom sheet: answer style, answer language, guided learning switch.
Future<void> zaPickStyle(
  BuildContext context, {
  required bool sw,
  required Color accent,
  required bool guided,
  required ValueChanged<bool> onGuided,
  required VoidCallback onChanged,
}) {
  var g = guided;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      Widget head(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
          child: Text(t, style: _xp(13, w: FontWeight.w700, c: _xMute)));
      Widget opt(ZaStyle s, bool sel, VoidCallback tap) => InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: tap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
              child: Row(children: [
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(s.name(sw),
                          style: _xp(15.5,
                              w: sel ? FontWeight.w700 : FontWeight.w500,
                              c: sel ? accent : _xInk)),
                      if (s.desc(sw).isNotEmpty)
                        Text(s.desc(sw),
                            style: _xp(12.5, w: FontWeight.w400, c: _xMute)),
                    ])),
                if (sel) Icon(Icons.check_rounded, color: accent, size: 22),
              ]),
            ),
          );
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.86),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                      child: Container(
                          width: 44,
                          height: 5,
                          decoration: BoxDecoration(
                              color: const Color(0xFFD9E2EC),
                              borderRadius: BorderRadius.circular(3)))),
                  head(sw ? 'MTINDO WA JIBU' : 'ANSWER STYLE'),
                  for (final s in ZaStyles.styles)
                    opt(s, ZaStyles.style == s.id, () {
                      ZaStyles.style = s.id;
                      ZaStyles.save();
                      setS(() {});
                      onChanged();
                    }),
                  head(sw ? 'LUGHA YA JIBU' : 'ANSWER LANGUAGE'),
                  for (final s in ZaStyles.langs)
                    opt(s, ZaStyles.lang == s.id, () {
                      ZaStyles.lang = s.id;
                      ZaStyles.save();
                      setS(() {});
                      onChanged();
                    }),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: _xLine),
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                    activeColor: accent,
                    title: Text(sw ? 'Hatua kwa hatua' : 'Guided learning',
                        style: _xp(15.5, w: FontWeight.w600)),
                    subtitle: Text(
                        sw
                            ? 'HaSwa AI anakupa kidokezo na swali, si jibu lote mara moja.'
                            : 'HaSwa AI gives a hint and a question, not the full answer at once.',
                        style: _xp(12.5, w: FontWeight.w400, c: _xMute)),
                    value: g,
                    onChanged: (v) {
                      g = v;
                      setS(() {});
                      onGuided(v);
                    },
                  ),
                ]),
          ),
        ),
      );
    }),
  );
}

/// A row for the "+" menu (pops the sheet, then runs [f]).
Widget zaPlusRow(BuildContext ctx, IconData ic, String t, String sub, Color ac,
        VoidCallback f) =>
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
            child: Center(child: Icon(ic, color: ac, size: 24)),
          ),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(t, style: _xp(16, w: FontWeight.w600)),
                Text(sub, style: _xp(13, w: FontWeight.w400, c: _xMute)),
              ])),
        ]),
      ),
    );

// -------------------------------------------------------------- thinking

class ZaThinking extends StatefulWidget {
  final int step;
  final bool sw;
  final Color accent;
  final Widget leading;
  const ZaThinking(
      {super.key,
      required this.step,
      required this.sw,
      required this.accent,
      required this.leading});
  @override
  State<ZaThinking> createState() => _ZaThinkingState();
}

class _ZaThinkingState extends State<ZaThinking>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1600))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final steps = ZaStyles.thinking;
    final cur = widget.step.clamp(0, steps.length - 1);
    final title = widget.sw ? 'Inafikiria' : 'Thinking';
    final ac = widget.accent;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          widget.leading,
          const SizedBox(width: 12),
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final t = _c.value * 3 - 1;
              return ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (r) => LinearGradient(
                    begin: Alignment(t - 1, 0),
                    end: Alignment(t + 1, 0),
                    colors: [_xMute, ac, _xMute]).createShader(r),
                child: Text(title, style: _xp(16, c: Colors.white)),
              );
            },
          ),
          AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Row(children: [
              for (var i = 0; i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 3, top: 6),
                  child: Opacity(
                    opacity: (0.25 +
                            0.75 *
                                math.max(0.0,
                                    math.sin((_c.value - i / 3) * 2 * math.pi)))
                        .clamp(0.0, 1.0)
                        .toDouble(),
                    child: Container(
                        width: 5,
                        height: 5,
                        decoration:
                            BoxDecoration(color: ac, shape: BoxShape.circle)),
                  ),
                ),
            ]),
          ),
        ]),
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          alignment: Alignment.topLeft,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i <= cur; i++)
              Padding(
                padding: const EdgeInsets.only(left: 38, top: 6),
                child: Row(children: [
                  Icon(
                      i < cur
                          ? Icons.check_circle_rounded
                          : Icons.more_horiz_rounded,
                      size: 15,
                      color: i < cur ? _xGreen : ac),
                  const SizedBox(width: 8),
                  Flexible(
                      child: Text(steps[i][widget.sw ? 1 : 0],
                          style: _xp(13.5,
                              w: FontWeight.w500,
                              c: i < cur ? _xMute : _xInk))),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

// ------------------------------------------------------------------ quiz

class ZaQuiz extends StatefulWidget {
  final Map data;
  final bool sw;
  final Color accent;
  const ZaQuiz(
      {super.key, required this.data, required this.sw, required this.accent});
  @override
  State<ZaQuiz> createState() => _ZaQuizState();
}

class _ZaQuizState extends State<ZaQuiz> {
  int i = 0;
  int score = 0;
  int? pick;
  bool done = false;

  List<Map> get _qs => widget.data['qs'] is List
      ? (widget.data['qs'] as List).whereType<Map>().toList()
      : <Map>[];

  void _restart() => setState(() {
        i = 0;
        score = 0;
        pick = null;
        done = false;
      });

  @override
  Widget build(BuildContext context) {
    final qs = _qs;
    if (qs.isEmpty) return const SizedBox.shrink();
    final sw = widget.sw;
    final ac = widget.accent;
    final box = BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _xLine));
    if (done) {
      final ratio = score / qs.length;
      final msg = ratio >= 0.8
          ? (sw ? 'Hongera sana! Uko vizuri kwenye mada hii.' : 'Great job! You know this topic well.')
          : ratio >= 0.5
              ? (sw ? 'Vizuri! Rudia maswali uliyokosea.' : 'Good! Review the ones you missed.')
              : (sw ? 'Usife moyo. Soma somo tena kisha jaribu tena.' : 'Keep going. Read the lesson again, then retry.');
      return Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(18),
        decoration: box,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$score / ${qs.length}',
              style: _xp(34, w: FontWeight.w700, c: ac)),
          const SizedBox(height: 4),
          Text(msg, style: _xp(15, w: FontWeight.w500)),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _restart,
            icon: const Icon(Icons.refresh_rounded, size: 20),
            label: Text(sw ? 'Jaribu tena' : 'Try again'),
          ),
        ]),
      );
    }
    final q = qs[i];
    final opts = q['o'] is List
        ? (q['o'] as List).map((e) => _xs(e)).toList()
        : <String>[];
    final ans = int.tryParse(_xs(q['a'])) ?? 0;
    final exp = _xs(q['e']).trim();
    final last = i == qs.length - 1;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(18),
      decoration: box,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${sw ? 'Swali' : 'Question'} ${i + 1} / ${qs.length}',
            style: _xp(12.5, w: FontWeight.w700, c: ac)),
        const SizedBox(height: 8),
        Text(_xs(q['q']), style: _xp(16.5, w: FontWeight.w600, h: 1.35)),
        const SizedBox(height: 12),
        for (var k = 0; k < opts.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: pick != null
                  ? null
                  : () => setState(() {
                        pick = k;
                        if (k == ans) score++;
                      }),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: pick == null
                      ? Colors.white
                      : (k == ans
                          ? _xGreen.withAlpha(30)
                          : (k == pick ? _xRed.withAlpha(30) : Colors.white)),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: pick == null
                          ? _xLine
                          : (k == ans
                              ? _xGreen
                              : (k == pick ? _xRed : _xLine)),
                      width: pick != null && (k == ans || k == pick) ? 1.6 : 1),
                ),
                child: Row(children: [
                  Expanded(
                      child: Text(opts[k],
                          style: _xp(15, w: FontWeight.w500, h: 1.3))),
                  if (pick != null && k == ans)
                    const Icon(Icons.check_circle_rounded,
                        color: _xGreen, size: 20),
                  if (pick != null && k == pick && k != ans)
                    const Icon(Icons.cancel_rounded, color: _xRed, size: 20),
                ]),
              ),
            ),
          ),
        if (pick != null && exp.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 6),
            child: Text(exp, style: _xp(13.5, w: FontWeight.w400, c: _xMute, h: 1.4)),
          ),
        if (pick != null)
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: ac),
              onPressed: () => setState(() {
                if (last) {
                  done = true;
                } else {
                  i++;
                  pick = null;
                }
              }),
              child: Text(last
                  ? (sw ? 'Maliza' : 'Finish')
                  : (sw ? 'Endelea' : 'Next')),
            ),
          ),
      ]),
    );
  }
}

// ------------------------------------------------------------- flashcards

class ZaCards {
  static const String _k = 'za_cards';

  static Future<List<Map<String, String>>> all() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_k);
      if (raw == null || raw.isEmpty) return [];
      final j = jsonDecode(raw);
      if (j is! List) return [];
      return j
          .whereType<Map>()
          .map((m) => {'q': _xs(m['q']), 'a': _xs(m['a'])})
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _put(List<Map<String, String>> l) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_k, jsonEncode(l));
    } catch (_) {}
  }

  /// Returns false when the same card is already saved.
  static Future<bool> add(String q, String a) async {
    final front = q.trim();
    final back = a.trim();
    if (front.isEmpty || back.isEmpty) return false;
    final l = await all();
    for (final c in l) {
      if (c['q'] == front && c['a'] == back) return false;
    }
    l.insert(0, {'q': front, 'a': back});
    if (l.length > 200) l.removeRange(200, l.length);
    await _put(l);
    return true;
  }

  static Future<void> removeAt(int idx) async {
    final l = await all();
    if (idx >= 0 && idx < l.length) {
      l.removeAt(idx);
      await _put(l);
    }
  }
}

class ZaCardsScreen extends StatefulWidget {
  final bool sw;
  final Color accent;
  const ZaCardsScreen({super.key, required this.sw, required this.accent});
  @override
  State<ZaCardsScreen> createState() => _ZaCardsScreenState();
}

class _ZaCardsScreenState extends State<ZaCardsScreen> {
  List<Map<String, String>> cards = [];
  bool loaded = false;
  int page = 0;
  final Set<int> flipped = {};
  final PageController pc = PageController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final l = await ZaCards.all();
    if (!mounted) return;
    setState(() {
      cards = l;
      loaded = true;
    });
  }

  String _plain(String t) => t
      .replaceAll(RegExp(r'```[\s\S]*?```'), ' ')
      .replaceAll(RegExp(r'[*#`_>|]'), '')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .trim();

  @override
  Widget build(BuildContext context) {
    final sw = widget.sw;
    final ac = widget.accent;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: _xInk,
        title: Text(sw ? 'Kadi zangu' : 'My flashcards',
            style: _xp(18, w: FontWeight.w700)),
      ),
      body: !loaded
          ? Center(child: CircularProgressIndicator(color: ac))
          : cards.isEmpty
              ? Center(
                  child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                      sw
                          ? 'Bado huna kadi. Bonyeza alama ya kuhifadhi chini ya jibu lolote la HaSwa AI.'
                          : 'No cards yet. Tap the save icon under any HaSwa AI answer.',
                      textAlign: TextAlign.center,
                      style: _xp(15, w: FontWeight.w400, c: _xMute, h: 1.4)),
                ))
              : Column(children: [
                  Expanded(
                    child: PageView.builder(
                      controller: pc,
                      itemCount: cards.length,
                      onPageChanged: (p) => setState(() => page = p),
                      itemBuilder: (_, k) {
                        final c = cards[k];
                        final back = flipped.contains(k);
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(22, 14, 22, 14),
                          child: GestureDetector(
                            onTap: () => setState(() {
                              if (back) {
                                flipped.remove(k);
                              } else {
                                flipped.add(k);
                              }
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: double.infinity,
                              padding: const EdgeInsets.all(22),
                              decoration: BoxDecoration(
                                color: back
                                    ? const Color(0xFFEEF3FB)
                                    : const Color(0xFFF7F9FC),
                                borderRadius: BorderRadius.circular(26),
                                border: Border.all(
                                    color: back ? ac : _xLine,
                                    width: back ? 1.6 : 1),
                              ),
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        back
                                            ? (sw ? 'JIBU' : 'ANSWER')
                                            : (sw ? 'SWALI' : 'QUESTION'),
                                        style: _xp(12,
                                            w: FontWeight.w700, c: ac)),
                                    const SizedBox(height: 14),
                                    Expanded(
                                      child: Center(
                                        child: SingleChildScrollView(
                                          child: Text(
                                              _plain(back ? c['a']! : c['q']!),
                                              textAlign: back
                                                  ? TextAlign.left
                                                  : TextAlign.center,
                                              style: _xp(back ? 16 : 22,
                                                  w: back
                                                      ? FontWeight.w400
                                                      : FontWeight.w600,
                                                  h: 1.4)),
                                        ),
                                      ),
                                    ),
                                    Center(
                                        child: Text(
                                            sw
                                                ? 'Gusa kadi kugeuza'
                                                : 'Tap the card to flip',
                                            style: _xp(12,
                                                w: FontWeight.w400,
                                                c: _xMute))),
                                  ]),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 18),
                    child: Row(children: [
                      Text('${page + 1} / ${cards.length}',
                          style: _xp(14, c: _xMute)),
                      const Spacer(),
                      IconButton(
                        tooltip: sw ? 'Futa kadi' : 'Delete card',
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: _xRed),
                        onPressed: () async {
                          final at = page;
                          await ZaCards.removeAt(at);
                          flipped.clear();
                          await _load();
                          if (mounted && cards.isNotEmpty) {
                            final to = at.clamp(0, cards.length - 1);
                            setState(() => page = to);
                            if (pc.hasClients) pc.jumpToPage(to);
                          }
                        },
                      ),
                    ]),
                  ),
                ]),
    );
  }
}
