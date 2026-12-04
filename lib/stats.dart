import 'dart:async';
import 'deck.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'lang.dart';
import 'bottombar.dart';

TextStyle _sp(double s, FontWeight w, Color c) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

const Color _ink = Color(0xFF1B2A41);
const Color _mute = Color(0xFF6B7785);

class ZTheme {
  static const List<Color> choices = [Color(0xFF0B79C7), Color(0xFFDC5732)];
  static final ValueNotifier<Color> accent = ValueNotifier<Color>(choices[0]);
  static bool _loaded = false;

  static void ensureLoaded() {
    if (_loaded) return;
    _loaded = true;
    LStats.startClock();
    SharedPreferences.getInstance().then((p) {
      final i = p.getInt('theme_idx') ?? 0;
      if (i > 0 && i < choices.length) accent.value = choices[i];
    });
  }

  static Future<void> set(int i) async {
    accent.value = choices[i];
    final p = await SharedPreferences.getInstance();
    await p.setInt('theme_idx', i);
  }
}

class LStats {
  static Timer? _t;

  static void startClock() {
    if (_t != null) return;
    _t = Timer.periodic(const Duration(seconds: 15), (_) async {
      final st = WidgetsBinding.instance.lifecycleState;
      if (st != null && st != AppLifecycleState.resumed) return;
      final p = await SharedPreferences.getInstance();
      await p.setInt('st_secs', (p.getInt('st_secs') ?? 0) + 15);
    });
  }

  static Future<void> quiz(bool ok) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('st_qa', (p.getInt('st_qa') ?? 0) + 1);
    if (ok) await p.setInt('st_qc', (p.getInt('st_qc') ?? 0) + 1);
  }

  static Future<void> openSubject(String key, String name) async {
    final p = await SharedPreferences.getInstance();
    final l = p.getStringList('st_subs') ?? <String>[];
    if (l.any((e) => e.startsWith('$key|'))) return;
    l.add('$key|$name');
    await p.setStringList('st_subs', l);
  }

  static Future<void> openLesson(String subject, String id) async {
    final p = await SharedPreferences.getInstance();
    final l = p.getStringList('st_lessons') ?? <String>[];
    final e = '$subject|$id';
    if (l.contains(e)) return;
    l.add(e);
    await p.setStringList('st_lessons', l);
  }

  // [subject name, topics opened] for every subject the user opened.
  static Future<List<List<String>>> opened() async {
    final p = await SharedPreferences.getInstance();
    final subs = p.getStringList('st_subs') ?? <String>[];
    final ls = p.getStringList('st_lessons') ?? <String>[];
    final out = <List<String>>[];
    final seen = <String>{};
    for (final s in subs) {
      final i = s.indexOf('|');
      final k = s.substring(0, i);
      seen.add(k);
      out.add([s.substring(i + 1), '${ls.where((e) => e.startsWith('$k|')).length}']);
    }
    for (final e in ls) {
      final k = e.substring(0, e.indexOf('|'));
      if (seen.add(k)) {
        out.add([k, '${ls.where((x) => x.startsWith('$k|')).length}']);
      }
    }
    return out;
  }

  static Future<void> openTopic(String subject, int id) async {
    final p = await SharedPreferences.getInstance();
    final l = p.getStringList('st_topics') ?? <String>[];
    final e = '$subject|$id';
    if (l.contains(e)) return;
    l.add(e);
    await p.setStringList('st_topics', l);
  }

  static Future<List<int>> read() async {
    final p = await SharedPreferences.getInstance();
    return [
      p.getInt('st_secs') ?? 0,
      p.getInt('st_qa') ?? 0,
      p.getInt('st_qc') ?? 0
    ];
  }
}

class _Sub {
  final String name;
  int done = 0, avail = 0, locked = 0;
  bool loaded = false;
  _Sub(this.name);
  int get total => done + avail + locked;
}

String _fmt(int s) {
  final h = s ~/ 3600, m = (s % 3600) ~/ 60;
  if (h > 0) return '${h}h ${m}m';
  if (m > 0) return '${m}m';
  return '${s}s';
}

// bubble
Widget _stat(Color ac, Color tint, IconData ic, String big, String label,
        String sub) =>
    Container(
      decoration: BoxDecoration(
          gradient: LinearGradient(
              colors: [Colors.white, tint],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE8EEF5)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))
          ]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(children: [
          Positioned(
              top: -34,
              right: -34,
              child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle, color: ac.withAlpha(22)))),
          Padding(
            padding: const EdgeInsets.all(16),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                      color: ac, borderRadius: BorderRadius.circular(14)),
                  child: Icon(ic, color: Colors.white, size: 26)),
              const SizedBox(height: 14),
              Text(big, style: _sp(30, FontWeight.w800, _ink)),
              const SizedBox(height: 4),
              Text(label, style: _sp(12.5, FontWeight.w700, ac)),
              const SizedBox(height: 6),
              Text(sub, style: _sp(12.5, FontWeight.w400, _mute)),
            ]),
          ),
        ]),
      ),
    );

class ZingStatsScreen extends StatefulWidget {
  const ZingStatsScreen({super.key});
  @override
  State<ZingStatsScreen> createState() => _ZingStatsState();
}

class _ZingStatsState extends State<ZingStatsScreen> {
  final List<_Sub> subs = [];
  bool loading = true;
  String? err;
  int secs = 0, qa = 0, qc = 0;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _loadOpened();
    _load();
  }

  List<List<String>> openedSubs = [];

  Future<void> _loadOpened() async {
    final o = await LStats.opened();
    if (!mounted) return;
    setState(() => openedSubs = o);
  }

  Future<void> _load() async {
    final g = ++_gen;
    if (mounted) {
      setState(() {
        loading = true;
        err = null;
        subs.clear();
      });
    }
    final loc = await LStats.read();
    final d = await Api.get('/api/catalog.php?a=subjects');
    if (!mounted || g != _gen) return;
    if (d['ok'] != true) {
      setState(() {
        loading = false;
        secs = loc[0];
        qa = loc[1];
        qc = loc[2];
        err = (d['error'] ??
                tr('Could not load subjects. Pull down to retry.',
                    'Imeshindwa kupakia masomo. Vuta chini kujaribu tena.'))
            .toString();
      });
      return;
    }
    setState(() {
      secs = loc[0];
      qa = loc[1];
      qc = loc[2];
    });
    final items = d['items'] is List ? d['items'] as List : <dynamic>[];
    for (final it in items) {
      if (it is! Map) continue;
      final m = Map<String, dynamic>.from(it);
      final k = '${m['k']}';
      final sub = _Sub('${m['name']}');
      subs.add(sub);
      if (mounted) setState(() {});
      final res = await Future.wait([
        for (var f = 1; f <= 4; f++)
          Api.get('/api/path.php?s=${Uri.encodeComponent(k)}&f=$f'),
      ]);
      if (!mounted || g != _gen) return;
      for (final r in res) {
        if (r['error'] != null || r['units'] is! List) continue;
        for (final u in (r['units'] as List)) {
          if (u is! Map || u['lessons'] is! List) continue;
          for (final l in (u['lessons'] as List)) {
            if (l is! Map) continue;
            final st = '${l['state']}';
            if (st == 'done') {
              sub.done++;
            } else if (st == 'current' || st == 'open') {
              sub.avail++;
            } else {
              sub.locked++;
            }
          }
        }
      }
      sub.loaded = true;
      setState(() {});
    }
    if (mounted && g == _gen) setState(() => loading = false);
  }

  Widget _leg(Color c, String t, int n, int total, Color ac) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(child: Text(t, style: _sp(13.5, FontWeight.w500, _ink))),
          Text('$n', style: _sp(14, FontWeight.w800, _ink)),
          const SizedBox(width: 8),
          SizedBox(
              width: 44,
              child: Text('${(n * 100 / total).round()}%',
                  textAlign: TextAlign.right,
                  style: _sp(12.5, FontWeight.w600, ac))),
        ]),
      );

  Widget _subCard(_Sub s, Color ac, Color tint) {
    final pct = s.done / s.total;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE8EEF5)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s.name, style: _sp(18, FontWeight.w700, _ink)),
        const SizedBox(height: 2),
        Text(tr('${s.total} lessons tracked', 'Masomo ${s.total} yanafuatiliwa'),
            style: _sp(13, FontWeight.w400, _mute)),
        const SizedBox(height: 14),
        Row(children: [
          SizedBox(
              width: 96,
              height: 96,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                    width: 96,
                    height: 96,
                    child: CircularProgressIndicator(
                        value: pct,
                        strokeWidth: 11,
                        backgroundColor: tint,
                        valueColor: AlwaysStoppedAnimation<Color>(ac))),
                Text('${s.done}/${s.total}',
                    style: _sp(16, FontWeight.w800, _ink)),
              ])),
          const SizedBox(width: 16),
          Expanded(
              child: Column(children: [
            _leg(ac, tr('Completed', 'Yamekamilika'), s.done, s.total, ac),
            _leg(const Color(0xFFFFB020), tr('Available', 'Yanapatikana'),
                s.avail, s.total, ac),
            _leg(const Color(0xFFC5CED9), tr('Locked', 'Yamefungwa'), s.locked,
                s.total, ac),
          ])),
        ]),
        const SizedBox(height: 14),
        ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: pct,
                minHeight: 10,
                backgroundColor: tint,
                valueColor: AlwaysStoppedAnimation<Color>(ac))),
        const SizedBox(height: 6),
        Text(
            tr('${(pct * 100).toStringAsFixed(1)}% complete',
                '${(pct * 100).toStringAsFixed(1)}% imekamilika'),
            style: _sp(12.5, FontWeight.w600, ac)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Color>(
        valueListenable: ZTheme.accent,
        builder: (_, ac, __) {
          final tint = Color.alphaBlend(ac.withAlpha(28), Colors.white);
          int done = 0, started = 0;
          for (final s in subs) {
            done += s.done;
            if (s.done > 0) started++;
          }
          final avg = qa == 0 ? null : (qc * 100 / qa);
          final shown = subs.where((s) => s.loaded && s.total > 0).toList();
          return Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: ac,
              foregroundColor: Colors.white,
              centerTitle: true,
              title: Text(tr('Learning Statistics', 'Takwimu za Kujifunza'),
                  style: _sp(20, FontWeight.w700, Colors.white)),
            ),
            body: RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Row(children: [
                    Expanded(
                        child: _stat(
                            ac,
                            tint,
                            Icons.check_circle_rounded,
                            '$done',
                            tr('LESSONS COMPLETED', 'MASOMO YALIYOKAMILIKA'),
                            tr('Finished lessons.', 'Masomo uliyomaliza.'))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _stat(
                            ac,
                            tint,
                            Icons.menu_book_rounded,
                            '$started',
                            tr('SUBJECTS STARTED', 'MASOMO YALIYOANZWA'),
                            tr('Subjects with progress.',
                                'Masomo yenye maendeleo.'))),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        child: _stat(
                            ac,
                            tint,
                            Icons.access_time_filled_rounded,
                            _fmt(secs),
                            tr('TIME IN APP', 'MUDA KWENYE APP'),
                            tr('Counted on this phone.',
                                'Unahesabiwa kwenye simu hii.'))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _stat(
                            ac,
                            tint,
                            Icons.edit_note_rounded,
                            '$qa',
                            tr('QUIZ ANSWERS', 'MAJIBU YA QUIZ'),
                            tr('Lesson quiz answers.',
                                'Majibu ya quiz za masomo.'))),
                  ]),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                        color: tint, borderRadius: BorderRadius.circular(22)),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              avg == null
                                  ? '\u2014'
                                  : '${avg.toStringAsFixed(1)}%',
                              style: _sp(30, FontWeight.w800, _ink)),
                          const SizedBox(height: 4),
                          Text(tr('AVERAGE QUIZ SCORE', 'WASTANI WA ALAMA'),
                              style: _sp(12.5, FontWeight.w700, ac)),
                          const SizedBox(height: 10),
                          ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                  value: avg == null ? 0 : avg / 100,
                                  minHeight: 10,
                                  backgroundColor: Colors.white,
                                  valueColor:
                                      AlwaysStoppedAnimation<Color>(ac))),
                        ]),
                  ),
                  const SizedBox(height: 22),
                  Text(tr('Subjects', 'Masomo'),
                      style: _sp(20, FontWeight.w800, _ink)),
                  const SizedBox(height: 12),
                  if (openedSubs.isNotEmpty) ...[
                    for (final o in openedSubs)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: tint,
                            borderRadius: BorderRadius.circular(18)),
                        child: Row(children: [
                          Icon(Icons.menu_book_rounded, color: ac, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(o[0],
                                  style: _sp(14.5, FontWeight.w700, _ink))),
                          Text(
                              tr('${o[1]} topics opened',
                                  'Mada ${o[1]} zimefunguliwa'),
                              style: _sp(12.5, FontWeight.w500, _mute)),
                        ]),
                      ),
                    const SizedBox(height: 6),
                  ],

                  if (err != null)
                    Text(err!, style: _sp(14, FontWeight.w500, _mute)),
                  if (shown.isNotEmpty)
                    ZCardDeck(
                        key: const ValueKey('deck'),
                        accent: ac,
                        cards: [for (final s in shown) _subCard(s, ac, tint)]),
                  if (loading && shown.isEmpty)
                    Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                            child: CircularProgressIndicator(color: ac))),
                  if (!loading && shown.isEmpty && err == null && openedSubs.isEmpty)
                    Text(
                        tr('No lesson progress to show yet.',
                            'Bado hakuna maendeleo ya kuonyesha.'),
                        style: _sp(14, FontWeight.w500, _mute)),
                  const SizedBox(height: 10),
                  Text(
                      tr('Time in app and quiz answers are counted on this phone, from this update onward.',
                          'Muda na majibu ya quiz vinahesabiwa kwenye simu hii, kuanzia update hii.'),
                      style: _sp(12, FontWeight.w400, _mute)),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            bottomNavigationBar: const ZingBottomBar(current: 2),
          );
        },
      );
}

class ZingThemeScreen extends StatelessWidget {
  const ZingThemeScreen({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Color>(
        valueListenable: ZTheme.accent,
        builder: (_, ac, __) => Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: ac,
            foregroundColor: Colors.white,
            centerTitle: true,
            title: Text(tr('Theme', 'Mandhari'),
                style: _sp(20, FontWeight.w700, Colors.white)),
          ),
          body: ListView(padding: const EdgeInsets.all(18), children: [
            Text(
                tr('Choose the accent colour for the bottom bar and the menu screens.',
                    'Chagua rangi ya bar ya chini na skrini za menyu.'),
                style: _sp(15, FontWeight.w400, _mute)),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xFFE8EEF5))),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Theme colour', 'Rangi ya mandhari'),
                        style: _sp(17, FontWeight.w700, _ink)),
                    const SizedBox(height: 14),
                    Row(children: [
                      for (var i = 0; i < ZTheme.choices.length; i++)
                        GestureDetector(
                          onTap: () => ZTheme.set(i),
                          child: Container(
                            margin: const EdgeInsets.only(right: 14),
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                                color: ZTheme.choices[i],
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                    color: ZTheme.choices[i] == ac
                                        ? _ink
                                        : Colors.transparent,
                                    width: 3)),
                            child: ZTheme.choices[i] == ac
                                ? const Icon(Icons.check_rounded,
                                    color: Colors.white, size: 32)
                                : null,
                          ),
                        ),
                    ]),
                  ]),
            ),
          ]),
          bottomNavigationBar: const ZingBottomBar(current: 2),
        ),
      );
}
