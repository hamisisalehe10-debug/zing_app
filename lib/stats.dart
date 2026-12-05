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

  static Future<Map<String, List<String>>> opens() async {
    final p = await SharedPreferences.getInstance();
    return {
      'subs': p.getStringList('st_subs') ?? <String>[],
      'topics': p.getStringList('st_topics') ?? <String>[],
      'units': p.getStringList('st_units') ?? <String>[],
    };
  }

  static Future<void> openUnit(String subject, int topic, String unit) async {
    final p = await SharedPreferences.getInstance();
    final l = p.getStringList('st_units') ?? <String>[];
    final e = '$subject|$topic|$unit';
    if (l.contains(e)) return;
    l.add(e);
    await p.setStringList('st_units', l);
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
  int covered = 0, active = 0, idle = 0, unitsOpen = 0, unitsTotal = 0;
  final List<String> gaps = [];
  _Sub(this.name);
  int get total => covered + active + idle;
}

String _fmt(int s) {
  final h = s ~/ 3600, m = (s % 3600) ~/ 60;
  if (h > 0) return '${h}h ${m}m';
  if (m > 0) return '${m}m';
  return '${s}s';
}

// bubble
Widget _stat(Color ac, Color tint, IconData ic, String big, String label,
        String sub, {Widget? extra}) =>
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
              if (extra != null) ...[const SizedBox(height: 12), extra],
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
  final Map<String, List<_Top>> _tops = {};
  int _si = 0;
  bool loading = true;
  String? err;
  int secs = 0, qa = 0, qc = 0, topicsN = 0, subjN = 0;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _items(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : <Map<String, dynamic>>[];

  Future<void> _load() async {
    final g = ++_gen;
    if (mounted) {
      setState(() {
        loading = true;
        err = null;
        subs.clear();
        _tops.clear();
        _si = 0;
      });
    }
    final loc = await LStats.read();
    final op = await LStats.opens();
    final tops = op['topics'] ?? <String>[];
    final units = op['units'] ?? <String>[];
    final names = <String>{};
    for (final e in tops) {
      final i = e.indexOf('|');
      if (i > 0) names.add(e.substring(0, i));
    }
    for (final e in op['subs'] ?? <String>[]) {
      final i = e.indexOf('|');
      if (i > 0) names.add(e.substring(i + 1));
    }
    if (!mounted || g != _gen) return;
    setState(() {
      secs = loc[0];
      qa = loc[1];
      qc = loc[2];
      topicsN = tops.length;
      subjN = names.length;
    });
    
    final d = await Api.get('/api/catalog.php?a=subjects');
    if (!mounted || g != _gen) return;
    if (d['ok'] != true) {
      setState(() {
        loading = false;
        err = (d['error'] ??
                tr('Could not load subjects. Pull down to retry.',
                    'Imeshindwa kupakia masomo. Vuta chini kujaribu tena.'))
            .toString();
      });
      return;
    }
    final its = _items(d['items']);
    its.sort((a, b) => (names.contains('${b['name']}') ? 1 : 0) - (names.contains('${a['name']}') ? 1 : 0));
    for (final m in its) {
      final name = '${m['name']}';
      final k = '${m['k']}';
      final sub = _Sub(name);
      final tl = <_Top>[];
      final r = await Api.get(
          '/api/catalog.php?a=topics&s=${Uri.encodeComponent(k)}');
      if (!mounted || g != _gen) return;
      for (final t in _items(r['items'])) {
        final id = int.tryParse('${t['id']}') ?? 0;
        final n = int.tryParse('${t['n']}') ?? 0;
        final opened = tops.contains('$name|$id');
        final u = units.where((e) => e.startsWith('$name|$id|')).length;
        tl.add(_Top('${t['title']}', '${t['cover'] ?? ''}', n, u > n ? n : u, opened));
        sub.unitsTotal += n;
        sub.unitsOpen += u > n ? n : u;
        if (n == 0 && opened) {
          sub.covered++;
        } else if (n > 0 && u >= n) {
          sub.covered++;
        } else if (opened || u > 0) {
          sub.active++;
        } else {
          sub.idle++;
          if (sub.gaps.length < 3) sub.gaps.add('${t['title']}');
        }
      }
      if (sub.total > 0) {
        _tops[name] = tl;
        setState(() => subs.add(sub));
      }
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

  Widget _tile(Color ac, Color tint, String big, String label) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: tint, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(big, style: _sp(18, FontWeight.w800, _ink)),
          const SizedBox(height: 2),
          Text(label, style: _sp(11, FontWeight.w700, ac)),
        ]),
      );

  List<Widget> _subjectSection(Color ac, Color tint) {
    if (subs.isEmpty) return const <Widget>[];
    final n = subs.length;
    final idx = _si >= n ? 0 : _si;
    final s = subs[idx];
    void go(int d) => setState(() => _si = (idx + d + n) % n);
    final outer = Color.lerp(ac, Colors.white, 0.82)!;
    final inner = Color.lerp(ac, Colors.white, 0.66)!;
    Widget arrow(IconData ic, int d) => GestureDetector(
          onTap: () => go(d),
          child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                      colors: [ac, Color.lerp(ac, Colors.black, 0.18)!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight)),
              child: Icon(ic, color: Colors.white)),
        );
    final extra = <Widget>[
      const SizedBox(height: 18),
      Text(tr('Topic progress', 'Maendeleo ya mada'),
          style: _sp(15, FontWeight.w800, _ink)),
      const SizedBox(height: 10),
      for (final t in (_tops[s.name] ?? const <_Top>[])) _topicRow(t, ac, tint),
    ];
    return [
      GestureDetector(
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (v < -150) {
            go(1);
          } else if (v > 150) {
            go(-1);
          }
        },
        child: Column(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
                color: tint, borderRadius: BorderRadius.circular(24)),
            child: Row(children: [
              arrow(Icons.arrow_back_rounded, -1),
              Expanded(
                  child: Column(children: [
                Text.rich(
                    TextSpan(children: [
                      TextSpan(
                          text: '${idx + 1}',
                          style: _sp(18, FontWeight.w800, ac)),
                      TextSpan(
                          text: ' / $n  ',
                          style: _sp(16, FontWeight.w400, _mute)),
                      TextSpan(
                          text: s.name, style: _sp(17, FontWeight.w800, _ink)),
                    ]),
                    textAlign: TextAlign.center),
                const SizedBox(height: 8),
                if (n <= 14)
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var i = 0; i < n; i++)
                      AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: i == idx ? 28 : 9,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                              color: i == idx ? ac : inner,
                              borderRadius: BorderRadius.circular(6))),
                  ]),
                const SizedBox(height: 8),
                Text(tr('Swipe or tap the arrows', 'Telezesha au bonyeza mishale'),
                    style: _sp(12.5, FontWeight.w400, _mute)),
              ])),
              arrow(Icons.arrow_forward_rounded, 1),
            ]),
          ),
          const SizedBox(height: 34),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(
              key: ValueKey('sub$idx'),
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                    left: 22,
                    right: -16,
                    top: -20,
                    bottom: 10,
                    child: Container(
                        decoration: BoxDecoration(
                            color: outer,
                            borderRadius: BorderRadius.circular(28)))),
                Positioned(
                    left: 11,
                    right: -8,
                    top: -10,
                    bottom: 12,
                    child: Container(
                        decoration: BoxDecoration(
                            color: inner,
                            borderRadius: BorderRadius.circular(28)))),
                _subCard(s, ac, tint, extra: extra),
              ]),
            ),
          ),
        ]),
      ),
    ];
  }

  Widget _topicRow(_Top t, Color ac, Color tint) {
    final p = t.pct.clamp(0.0, 1.0).toDouble();
    final status = p >= 1
        ? tr('Completed', 'Imekamilika')
        : (p > 0 || t.opened)
            ? tr('In progress', 'Inaendelea')
            : tr('Not attempted', 'Haijaanza');
    Widget chip(String x, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
        child: Text(x, style: _sp(12.5, FontWeight.w700, fg)));
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: const Color(0xFFF8FBFE),
          borderRadius: BorderRadius.circular(22)),
      child: Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 62,
              height: 62,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                    width: 62,
                    height: 62,
                    child: CircularProgressIndicator(
                        value: p,
                        strokeWidth: 7,
                        backgroundColor: tint,
                        valueColor: AlwaysStoppedAnimation<Color>(ac))),
                Text('${(p * 100).round()}%',
                    style: _sp(13, FontWeight.w800, _ink)),
              ])),
          const SizedBox(width: 14),
          Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t.title, style: _sp(15, FontWeight.w700, _ink)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (t.n > 0)
                chip(tr('${t.u}/${t.n} lessons', '${t.u}/${t.n} masomo'), tint, ac),
              chip(status, p > 0 ? tint : const Color(0xFFE3E5E8),
                  p > 0 ? ac : _mute),
            ]),
          ])),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: p,
                minHeight: 9,
                backgroundColor: tint,
                valueColor: AlwaysStoppedAnimation<Color>(ac))),
      ]),
    );
  }

  List<Widget> _topStats(Color ac, Color tint) {
    final all = <_Top>[];
    for (final l in _tops.values) {
      all.addAll(l);
    }
    final up = all.where((t) => t.pct > 0).toList()
      ..sort((a, b) => b.pct.compareTo(a.pct));
    final top = up.take(8).toList();
    return [
      const SizedBox(height: 26),
      Text(tr('Top statistics', 'Takwimu za juu'),
          style: _sp(20, FontWeight.w800, _ink)),
      const SizedBox(height: 4),
      Text(tr('Topics with the most progress.', 'Mada zenye maendeleo makubwa zaidi.'),
          style: _sp(13, FontWeight.w400, _mute)),
      const SizedBox(height: 12),
      if (top.isEmpty)
        Text(tr('Open lessons to see your top topics here.', 'Fungua masomo ili mada zako bora zionekane hapa.'),
            style: _sp(13.5, FontWeight.w500, _mute))
      else
        LayoutBuilder(builder: (c, bc) {
          final w = (bc.maxWidth - 12) / 2;
          return Wrap(spacing: 12, runSpacing: 12, children: [
            for (final t in top) SizedBox(width: w, child: _topCard(t, ac, tint)),
          ]);
        }),
    ];
  }

  Widget _topCard(_Top t, Color ac, Color tint) {
    final p = t.pct.clamp(0.0, 1.0).toDouble();
    Widget ph() => Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
            color: tint, borderRadius: BorderRadius.circular(16)),
        child: Icon(Icons.menu_book_rounded, color: ac, size: 28));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [
            BoxShadow(
                color: Color(0x14000000), blurRadius: 12, offset: Offset(0, 4))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: t.cover.isEmpty
                  ? ph()
                  : Image.network(t.cover,
                      width: 58,
                      height: 58,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => ph())),
          const SizedBox(width: 10),
          Expanded(
              child: Text('${(p * 100).toStringAsFixed(1)}%',
                  style: _sp(19, FontWeight.w800, ac))),
        ]),
        const SizedBox(height: 10),
        ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Text(t.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _sp(14, FontWeight.w700, _ink))),
        const SizedBox(height: 10),
        ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
                value: p,
                minHeight: 8,
                backgroundColor: tint,
                valueColor: AlwaysStoppedAnimation<Color>(ac))),
      ]),
    );
  }

  Widget _subCard(_Sub s, Color ac, Color tint,
      {List<Widget> extra = const <Widget>[]}) {
    final mid = Color.lerp(ac, Colors.white, 0.5)!;
    final pct = s.unitsTotal == 0 ? 0.0 : s.unitsOpen / s.unitsTotal;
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
        Text(tr('${s.total} topics tracked', 'Mada ${s.total} zinafuatiliwa'),
            style: _sp(13, FontWeight.w400, _mute)),
        if (s.gaps.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                  color: tint, borderRadius: BorderRadius.circular(14)),
              child: Text(tr('Coverage gaps', 'Mapengo'),
                  style: _sp(12, FontWeight.w700, ac))),
          const SizedBox(height: 6),
          Text(
              tr('Priority topics: ${s.gaps.join(', ')}',
                  'Mada za kipaumbele: ${s.gaps.join(', ')}'),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: _sp(12.5, FontWeight.w400, _mute)),
        ],
        const SizedBox(height: 12),
        Row(children: [
          SizedBox(
              width: 96,
              height: 96,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(
                    width: 96,
                    height: 96,
                    child: CircularProgressIndicator(
                        value: (s.covered + s.active) / s.total,
                        strokeWidth: 11,
                        backgroundColor: tint,
                        valueColor: AlwaysStoppedAnimation<Color>(mid))),
                SizedBox(
                    width: 96,
                    height: 96,
                    child: CircularProgressIndicator(
                        value: s.covered / s.total,
                        strokeWidth: 11,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(ac))),
                Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${s.covered}/${s.total}',
                      style: _sp(16, FontWeight.w800, _ink)),
                  Text(tr('COVERED', 'IMEKAMILIKA'),
                      style: _sp(8.5, FontWeight.w700, _mute)),
                ]),
              ])),
          const SizedBox(width: 16),
          Expanded(
              child: Column(children: [
            _leg(ac, tr('Covered', 'Yamekamilika'), s.covered, s.total, ac),
            _leg(mid, tr('Active', 'Yanaendelea'), s.active, s.total, ac),
            _leg(const Color(0xFFC5CED9), tr('Not started', 'Hayajaanza'),
                s.idle, s.total, ac),
          ])),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
              child: _tile(ac, tint, '${(pct * 100).toStringAsFixed(1)}%',
                  tr('SUBJECT PROGRESS', 'MAENDELEO'))),
          const SizedBox(width: 10),
          Expanded(
              child: _tile(ac, tint, '${s.covered}/${s.total}',
                  tr('COVERAGE DEPTH', 'KINA CHA UFUNIKAJI'))),
        ]),
        ...extra,
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Color>(
        valueListenable: ZTheme.accent,
        builder: (_, ac, __) {
          final tint = Color.alphaBlend(ac.withAlpha(28), Colors.white);
          final avg = qa == 0 ? null : (qc * 100 / qa);
          return Scaffold(
            backgroundColor: const Color(0xFFF7F9FC),
            appBar: AppBar(
              backgroundColor: ac,
              foregroundColor: Colors.white,
              centerTitle: true,
              title: Text(tr('Learning Statistics', 'Takwimu za Kujifunza'),
                  style: _sp(18, FontWeight.w700, Colors.white)),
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
                            Icons.auto_stories_rounded,
                            '$topicsN',
                            tr('TOPICS OPENED', 'MADA ZILIZOFUNGULIWA'),
                            tr('Topics you have opened.',
                                'Mada ulizozifungua.'))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _stat(
                            ac,
                            tint,
                            Icons.menu_book_rounded,
                            '$subjN',
                            tr('SUBJECTS OPENED', 'MASOMO YALIYOFUNGULIWA'),
                            tr('Subjects reached at least once.',
                                'Masomo uliyoyafikia angalau mara moja.'))),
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
                            tr('Quiz answers you gave.',
                                'Majibu ya quiz uliyotoa.'))),
                  ]),
                  const SizedBox(height: 12),
                  _stat(
                      ac,
                      tint,
                      Icons.bar_chart_rounded,
                      avg == null ? '\u2014' : '${avg.toStringAsFixed(1)}%',
                      tr('AVERAGE QUIZ SCORE', 'WASTANI WA ALAMA'),
                      tr('Average score from quizzes.',
                          'Wastani wa alama za quiz.'),
                      extra: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                              value: avg == null ? 0 : avg / 100,
                              minHeight: 10,
                              backgroundColor: Colors.white,
                              valueColor: AlwaysStoppedAnimation<Color>(ac)))),
                  const SizedBox(height: 22),
                  Text(tr('Subject and topic progress', 'Maendeleo ya masomo na mada'),
                      style: _sp(20, FontWeight.w800, _ink)),
                  const SizedBox(height: 4),
                  Text(
                      tr('Each subject leads with a visual breakdown before the detailed topic list.',
                          'Kila somo linaanza na muhtasari wa picha kabla ya orodha ya mada.'),
                      style: _sp(13, FontWeight.w400, _mute)),
                  const SizedBox(height: 12),
                  if (err != null)
                    Text(err!, style: _sp(14, FontWeight.w500, _mute)),
                  ..._subjectSection(ac, tint),
                  if (loading && subs.isEmpty)
                    Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                            child: CircularProgressIndicator(color: ac))),
                  if (!loading && subs.isEmpty && err == null)
                    Text(
                        tr('Open a subject and a topic to start tracking your progress.',
                            'Fungua somo na mada ili kuanza kufuatilia maendeleo yako.'),
                        style: _sp(14, FontWeight.w500, _mute)),
                  ..._topStats(ac, tint),
                  const SizedBox(height: 10),
                  Text(
                      tr('Time in app, topics and quiz answers are counted on this phone, from this update onward.',
                          'Muda, mada na majibu ya quiz vinahesabiwa kwenye simu hii, kuanzia update hii.'),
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


class _Top {
  final String title, cover;
  final int n, u;
  final bool opened;
  _Top(this.title, this.cover, this.n, this.u, this.opened);
  double get pct => n == 0 ? (opened ? 1.0 : 0.0) : u / n;
}
