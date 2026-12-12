import 'package:connectivity_plus/connectivity_plus.dart';
import 'zcache.dart';
import 'm3d.dart';
import 'lab_screen.dart';
import 'ls_scale.dart';
import 'stats.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'tie_note.dart';
import 'revision.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'api.dart';
import 'lang.dart';
import 'mathtext.dart';

const Color _b1 = Color(0xFF0B79C7);
const Color _bar = Color(0xFF6AB7E8);
const Color _ink = Color(0xFF1B2A41);
const Color _mut = Color(0xFF8A97A6);
const Color _box = Color(0xFFD9EEFB);
const Color _green = Color(0xFF2EA44F);

TextStyle _p(double s, FontWeight w, Color c) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

TextStyle _sys(double s, FontWeight w, Color c) => TextStyle(fontSize: s, fontWeight: w, color: c);

List<Map<String, dynamic>> _list(dynamic x) => (x as List? ?? [])
    .map((e) => Map<String, dynamic>.from(e as Map))
    .toList();

class TopicScreen extends StatefulWidget {
  final int id;
  final String subjectName, title, lessonId;
  const TopicScreen(
      {super.key,
      required this.id,
      required this.subjectName,
      required this.title,
      this.lessonId = ''});
  @override
  State<TopicScreen> createState() => _TopicState();
}

class _TopicState extends State<TopicScreen> {
  final GlobalKey<ScaffoldState> _sk = GlobalKey<ScaffoldState>();
  final ScrollController _sc = ScrollController();
  bool _hdr = true;
  List<Map<String, dynamic>> units = [];
  String video = '';
  String videoHd = '';
  bool loading = true, unitLoading = false;
  String? err, unitErr;
  int cur = 0;
  Map<String, dynamic>? unit;

  @override
  void initState() {
    super.initState();
    LStats.openTopic(widget.subjectName, widget.id);
    _load();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      err = null;
    });
    final d = await Api.get('/api/catalog.php?a=topic&id=${widget.id}');
    if (!mounted) return;
    if (d['ok'] != true) {
      setState(() {
        loading = false;
        err = (d['error'] ??
                tr('Could not load this topic.', 'Imeshindwa kupakia mada hii.'))
            .toString();
      });
      return;
    }
    setState(() {
      loading = false;
      units = _list(d['units']);
      video = '${d['video'] ?? ''}';
      videoHd = '${d['video_hd'] ?? ''}';
    });
    if (units.isNotEmpty) {
      final i = widget.lessonId.isEmpty
          ? -1
          : units.indexWhere((u) => '${u['id']}' == widget.lessonId);
      _loadUnit(i >= 0 ? i : 0);
    }
  }

  Future<void> _prefetch(int j) async {
    if (j < 0 || j >= units.length) return;
    final uid = '${units[j]['id']}';
    try {
      final d = await Api.get(
          '/api/catalog.php?a=unit&l=${Uri.encodeComponent(uid)}');
      if (d['ok'] != true) return;
      await ZCache.put('u$uid', jsonEncode(d));
      final t = '${d['tie'] ?? ''}';
      if (t.startsWith('http')) await ZCache.saveHtml(t, 'h$uid');
    } catch (_) {}
  }

  Future<void> _loadUnit(int i) async {
    LStats.openUnit(widget.subjectName, widget.id, '${units[i]['id']}');
    setState(() {
      cur = i;
      _hdr = true;
      unitLoading = true;
      unitErr = null;
      unit = null;
    });
    if (_sc.hasClients) _sc.jumpTo(0);
    final uid = '${units[i]['id']}';
    var d = await Api.get(
        '/api/catalog.php?a=unit&l=${Uri.encodeComponent(uid)}');
    if (d['ok'] == true) {
      ZCache.put('u$uid', jsonEncode(d));
    } else {
      final c = await ZCache.get('u$uid');
      if (c != null) {
        try {
          d = jsonDecode(c);
        } catch (_) {}
      }
    }
    if (!mounted || cur != i) return;
    _prefetch(i + 1);
    setState(() {
      unitLoading = false;
      if (d['ok'] == true) {
        unit = d;
      } else {
        unitErr = (d['error'] ??
                tr('Could not load this lesson.', 'Imeshindwa kupakia somo hili.'))
            .toString();
      }
    });
  }

  Widget _drawer() => Drawer(
        backgroundColor: Colors.white,
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Text(tr('Competencies', 'Umahiri'),
                    style: _p(22, FontWeight.w700, ZTheme.accent.value))),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 20),
                itemCount: units.length,
                itemBuilder: (c, i) {
                  final on = i == cur;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Material(
                      color: on ? Color.alphaBlend(ZTheme.accent.value.withAlpha(150), Colors.white) : const Color(0xFFEAEEF9),
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.pop(c);
                          _loadUnit(i);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 18),
                          child: Row(children: [
                            Icon(Icons.description_rounded,
                                color: on ? Colors.white : _ink),
                            const SizedBox(width: 14),
                            Expanded(
                                child: Text('${units[i]['title']}',
                                    style: _p(16, FontWeight.w500,
                                        on ? Colors.white : _ink))),
                          ]),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      );

  Widget _navBtn(String t, VoidCallback f) => ElevatedButton(
        onPressed: f,
        style: ElevatedButton.styleFrom(
            backgroundColor: Color.alphaBlend(ZTheme.accent.value.withAlpha(150), Colors.white),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14))),
        child: Text(t, style: _p(17, FontWeight.w600, Colors.white)),
      );

  Widget _quizBtn(Map d, List ex) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => Scaffold(
                    backgroundColor: Colors.white,
                    appBar: AppBar(
                        backgroundColor: Colors.white,
                        elevation: 0,
                        iconTheme: const IconThemeData(color: Colors.black87),
                        title: Text('Quiz',
                            style: _p(18, FontWeight.w700, ZTheme.accent.value))),
                    body: ListView(
                        padding: const EdgeInsets.all(16),
                        children: () {
                          final l = <Widget>[];
                          var n = 0;
                          for (final q in ex) {
                            if (q['k'] == 'quiz') {
                              n++;
                              l.add(_QuizCard(key: ValueKey('qz-${d['id']}-$n'), q: q, n: n));
                            } else if (q['k'] == 'match') {
                              l.add(_PairsCard(pairs: (q['pairs'] as List? ?? [])));
                            }
                          }
                          return l;
                        }())))),
            icon: const Icon(Icons.quiz_rounded, color: Colors.white),
            label: Text('Quiz (${ex.length})',
                style: _p(17, FontWeight.w600, Colors.white)),
            style: ElevatedButton.styleFrom(
                backgroundColor: ZTheme.accent.value,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14))),
          ),
        ),
      );

  String _hex(Color c) => '#${(c.value & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  void _openQuiz(Map d, List ex) => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.black87),
              title: Text('Quiz', style: _p(18, FontWeight.w700, ZTheme.accent.value))),
          body: ListView(
              padding: const EdgeInsets.all(16),
              children: () {
                final l = <Widget>[];
                var n = 0;
                for (final q in ex) {
                  if (q['k'] == 'quiz') {
                    n++;
                    l.add(_QuizCard(key: ValueKey('qz-${d['id']}-$n'), q: q, n: n));
                  } else if (q['k'] == 'match') {
                    l.add(_PairsCard(pairs: (q['pairs'] as List? ?? [])));
                  }
                }
                return l;
              }()))));

  Map? _navTarget(bool next) {
    final i = next ? cur + 1 : cur - 1;
    if (i >= 0 && i < units.length) {
      return {'id': units[i]['id'], 'title': units[i]['title'], 'same': true, 'i': i};
    }
    final dynamic u = unit;
    final nv = u is Map ? u['nav'] : null;
    final t = nv is Map ? nv[next ? 'next' : 'prev'] : null;
    if (t is Map && t['topic_id'] != null) {
      return {'id': t['id'], 'title': t['title'], 'topic': t['topic'], 'topic_id': t['topic_id'], 'same': false};
    }
    return null;
  }

  void _go(Map t) {
    if (t['same'] == true) {
      _loadUnit(t['i'] as int);
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
        builder: (_) => TopicScreen(
            id: (t['topic_id'] as num).toInt(),
            subjectName: widget.subjectName,
            title: '${t['topic']}',
            lessonId: '${t['id']}')));
  }

  Widget _navCard(bool next, Map? t) {
    if (t == null) return const Expanded(child: SizedBox());
    final c = Color.alphaBlend(ZTheme.accent.value.withAlpha(190), Colors.white);
    final sub = t['same'] == true ? '' : '${t['topic']}';
    return Expanded(
        child: Padding(
            padding: EdgeInsets.only(left: next ? 6 : 0, right: next ? 0 : 6),
            child: Material(
                color: c,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _go(t),
                    child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                            crossAxisAlignment: next ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                            children: [
                              Text(next ? tr('Next', 'Mbele') : tr('Prev', 'Nyuma'),
                                  style: _p(12, FontWeight.w600, Colors.white70)),
                              const SizedBox(height: 2),
                              Text('${t['title']}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: next ? TextAlign.right : TextAlign.left,
                                  style: _p(14, FontWeight.w700, Colors.white)),
                              if (sub.isNotEmpty)
                                Text(sub,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _p(11, FontWeight.w500, Colors.white70)),
                            ]))))));
  }

  Widget _nav() => Padding(
        padding: EdgeInsets.only(top: 24, bottom: 36 + MediaQuery.of(context).padding.bottom),
        child: Row(children: [_navCard(false, _navTarget(false)), _navCard(true, _navTarget(true))]),
      );

  String _it(dynamic it) => it is List && it.isNotEmpty ? '${it.last}' : '$it';

  Widget _table(List rows) {
    final r = rows.map((e) => (e as List).map((c) => '$c').toList()).toList();
    final cols = r.fold<int>(0, (m, e) => e.length > m ? e.length : m);
    if (cols == 0) return const SizedBox();
    final st = _sys(14, FontWeight.w400, _ink);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: LayoutBuilder(builder: (context, cs) {
        final cw = (cs.maxWidth / cols).clamp(120.0, 420.0).toDouble();
        final tbl = Table(
          defaultColumnWidth: cw * cols > cs.maxWidth ? FixedColumnWidth(cw) : const FlexColumnWidth(),
          border: TableBorder.all(color: const Color(0xFFCCCCCC)),
          children: [
            for (var i = 0; i < r.length; i++)
              TableRow(
                decoration: const BoxDecoration(color: Colors.white),
                children: [
                  for (var j = 0; j < cols; j++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      child: MathText(j < r[i].length ? r[i][j] : '',
                          style: i == 0 ? st.copyWith(fontWeight: FontWeight.w600) : st),
                    ),
                ],
              ),
          ],
        );
        return cw * cols > cs.maxWidth
            ? SingleChildScrollView(scrollDirection: Axis.horizontal, child: tbl)
            : tbl;
      }),
    );
  }

  Widget _block(Map<String, dynamic> b) {
    final title = '${b['title'] ?? ''}';
    final text = '${b['text'] ?? ''}';
    final items = (b['items'] as List? ?? []);
    final svg = '${b['svg'] ?? ''}';
    final img = '${b['img'] ?? ''}';
    final isDef = RegExp(r'definition|meaning of|what is|concept of', caseSensitive: false).hasMatch(title);
    final cap = '${b['caption'] ?? ''}';
    final body = _sys(21, FontWeight.w400, const Color(0xFF111111)).copyWith(height: 1.625);
    if (RegExp(r'^(Activity|Task|Exercise|Example|Questions?|Maswali|Shughuli|Kazi)\b', caseSensitive: false).hasMatch(title)) {
      final cs = '${b['c'] ?? ''}';
      final hc = RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(cs) ? Color(int.parse('FF${cs.substring(1)}', radix: 16)) : const Color(0xFF12BBEA);
      final hf = hc.computeLuminance() > 0.55 ? const Color(0xFF111111) : Colors.white;
      return Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Container(
          decoration:
              BoxDecoration(border: Border.all(color: const Color(0xFFBBD9EE))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: double.infinity,
                color: hc,
                padding: const EdgeInsets.all(12),
                child: Text(title, style: _sys(17, FontWeight.w700, hf))),
            Container(
                width: double.infinity,
                color: Color.alphaBlend(ZTheme.accent.value.withAlpha(36), Colors.white),
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (text.isNotEmpty) _noteText(text, body, isDef),
                  for (var i = 0; i < items.length; i++)
                    Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: MathText('${i + 1}.  ${_it(items[i])}', style: body, align: TextAlign.left)),
                ])),
          ]),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (title.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(title, style: _sys(17, FontWeight.w700, const Color(0xFF0B8FD1)))),
        if (text.isNotEmpty) _noteText(text, body, isDef),
        for (final it in items)
          Padding(
              padding: const EdgeInsets.only(top: 6, left: 40),
              child: MathText('\u2022  ${_it(it)}', style: body, align: TextAlign.left)),
        if (svg.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(child: _m3dAny(b['m3d'], svg, '$title $text', SvgPicture.string(svg, height: 220)))),
        if (b['links'] is List)
          for (var i = 0; i < (b['links'] as List).length; i++)
            _labButton(context, (b['links'] as List)[i], i),
        if (b['table'] is List) _table(b['table'] as List),
        if (img.startsWith('http'))
          Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(children: [
                _m3dAny(b['m3d'], '', '$title $text $cap', ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(img, width: (b['w'] is num && (b['w'] as num) > 0) ? (b['w'] as num).toDouble() : null, fit: BoxFit.contain))),
                if (cap.isNotEmpty)
                  Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(cap,
                          textAlign: TextAlign.center,
                          style: _p(12.5, FontWeight.w500, _mut))),
              ])),
      ]),
    );
  }

  List<Widget> _unitWidgets() {
    if (unitLoading) {
      return [
        Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator(color: ZTheme.accent.value)))
      ];
    }
    if (unitErr != null) {
      return [
        Padding(
            padding: const EdgeInsets.all(30),
            child: Center(
                child: Text(unitErr!,
                    textAlign: TextAlign.center,
                    style: _p(15, FontWeight.w500, _mut))))
      ];
    }
    final d = unit;
    if (d == null) return [];
    final tie = '${d['tie'] ?? ''}';
    if (false && tie.startsWith('http')) {
      final tw = <Widget>[TieNote(key: ValueKey(tie), url: tie)];
      for (final b in _list(d['blocks'])) {
        if (b['m3d'] != null || b['links'] is List) tw.add(_block(b));
      }
      final tex = _list(d['exercise']);
      if (tex.isNotEmpty) tw.add(_quizBtn(d, tex));
      return tw;
    }
    final blocks = _list(d['blocks']);
    final ex = _list(d['exercise']);
    final w = <Widget>[for (final b in blocks) _block(b)];
    if (ex.isNotEmpty) w.add(_quizBtn(d, ex));
    if (false && ex.isNotEmpty) {
      w.add(const Divider(height: 30));
      w.add(Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(tr('Revision exercise', 'Mazoezi ya marudio'),
              style: _p(22, FontWeight.w700, ZTheme.accent.value))));
      var n = 0;
      for (final q in ex) {
        if (q['k'] == 'quiz') {
          n++;
          w.add(_QuizCard(key: ValueKey('${d['id']}-$n'), q: q, n: n));
        } else if (q['k'] == 'match') {
          w.add(_PairsCard(pairs: (q['pairs'] as List? ?? [])));
        }
      }
    }
    w.add(_nav());
    return w;
  }

  Widget _body() {
    if (loading) {
      return Center(child: CircularProgressIndicator(color: ZTheme.accent.value));
    }
    if (err != null) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(30),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(err!,
                    textAlign: TextAlign.center,
                    style: _p(15, FontWeight.w500, _mut)),
                const SizedBox(height: 12),
                TextButton(
                    onPressed: _load, child: Text(tr('Try again', 'Jaribu tena'))),
              ])));
    }
    final u0 = unit;
    if (!unitLoading && unitErr == null && u0 != null && '${u0['tie'] ?? ''}'.startsWith('http')) {
      final tu = '${u0['tie']}';
      final ex0 = _list(u0['exercise']);
      final isRev = RegExp('revision', caseSensitive: false).hasMatch('${u0['title'] ?? ''}');
      final bl0 = _list(u0['blocks']);
      final x3 = bl0.where((b) => b['m3d'] != null).toList();
      final lw = <Widget>[
        for (final b in bl0)
          if (b['links'] is List)
            for (var i = 0; i < (b['links'] as List).length; i++)
              _labButton(context, (b['links'] as List)[i], i),
      ];
      final hasHdr = (video.isNotEmpty && cur == 0) || lw.isNotEmpty;
      final pv = _navTarget(false);
      final nx = _navTarget(true);
      Map<String, String> navItem(String k, Map? t) => t == null
          ? {'k': 'none'}
          : {
              'k': k,
              't': k == 'prev' ? tr('Prev', 'Nyuma') : tr('Next', 'Mbele'),
              's': '${t['title']}',
              'u': t['same'] == true ? '' : '${t['topic']}'
            };
      final navs = (pv == null && nx == null)
          ? <Map<String, String>>[]
          : [navItem('prev', pv), navItem('next', nx)];
      final bar = jsonEncode({
        'n': _hex(Color.alphaBlend(ZTheme.accent.value.withAlpha(190), Colors.white)),
        'q': _hex(ZTheme.accent.value),
        'b': [
          if (isRev) {'k': 'rev', 't': 'Revision exercise'},
          if (ex0.isNotEmpty) {'k': 'quiz', 't': 'Quiz (${ex0.length})'},
          ...navs,
        ],
      });
      return Column(children: [
        if (hasHdr)
          ClipRect(
              child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: _hdr ? 1.0 : 0.0),
                  duration: const Duration(milliseconds: 220),
                  builder: (_, v, child) => Align(
                      alignment: Alignment.topCenter, heightFactor: v, child: child),
                  child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                      child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (video.isNotEmpty && cur == 0)
                              _VideoBox(key: ValueKey(video + videoHd), url: video, hd: videoHd),
                            ...lw,
                          ])))),
        Expanded(
            child: TieNote(
          key: ValueKey(tu),
          url: tu,
          bar: bar,
          ck: 'h${units[cur]['id']}',
          onScroll: (y) {
            final h = y < 10 ? true : (y > 80 ? false : _hdr);
            if (h != _hdr && mounted) setState(() => _hdr = h);
          },
          onAct: (a) {
            if (a == 'quiz') {
              _openQuiz(u0, ex0);
            } else if (a == 'prev' || a == 'next') {
              final t = _navTarget(a == 'next');
              if (t != null) _go(t);
            } else if (a == 'rev') {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => RevisionScreen(lid: '${u0['id']}', title: '${u0['title'] ?? ''}')));
            } else if (a == 'x3') {
              showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: const Color(0xFFFBFCFE),
                  builder: (_) => SizedBox(
                      height: MediaQuery.of(context).size.height * 0.85,
                      child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [for (final b in x3) _block(b)])));
            }
          },
        )),
      ]);
    }
    return ListView(
      controller: _sc,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
      children: [
        if (video.isNotEmpty && cur == 0)
          Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: _VideoBox(key: ValueKey(video + videoHd), url: video, hd: videoHd)),
        Text(widget.title, style: _p(20, FontWeight.w700, _ink)),
        if (units.isNotEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 14),
              child: Text('${units[cur]['title']}',
                  style: _p(14, FontWeight.w600, ZTheme.accent.value))),
        if (units.isEmpty)
          Padding(
              padding: const EdgeInsets.only(top: 30),
              child: Center(
                  child: Text(tr('Lessons coming soon.', 'Masomo yanakuja hivi karibuni.'),
                      style: _p(15, FontWeight.w500, _mut)))),
        ..._unitWidgets(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        key: _sk,
        backgroundColor: const Color(0xFFFBFCFE),
        endDrawer: units.isEmpty ? null : _drawer(),
        appBar: AppBar(
          backgroundColor: Color.alphaBlend(ZTheme.accent.value.withAlpha(150), Colors.white),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: Text(widget.subjectName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _p(20, FontWeight.w700, Colors.white)),
          actions: [
            if (units.isNotEmpty)
              IconButton(
                  icon: const Icon(Icons.menu_rounded, size: 30),
                  onPressed: () => _sk.currentState?.openEndDrawer()),
          ],
        ),
        body: _body(),
      );
}

class _VideoBox extends StatefulWidget {
  final String url;
  final String hd;
  const _VideoBox({super.key, required this.url, this.hd = ''});
  @override
  State<_VideoBox> createState() => _VideoBoxState();
}

class _VideoBoxState extends State<_VideoBox> {
  late final WebViewController c;

  // Wi-Fi au Ethernet -> HD; data ya simu -> 360p
  Future<String> _pick() async {
    if (widget.hd.isEmpty) return widget.url;
    try {
      final dynamic r = await Connectivity().checkConnectivity();
      final List list = r is List ? r : [r];
      final fast = list.contains(ConnectivityResult.wifi) ||
          list.contains(ConnectivityResult.ethernet);
      return fast ? widget.hd : widget.url;
    } catch (_) {
      return widget.url;
    }
  }

  Future<void> _load() async {
    final url = await _pick();
    final isFile = RegExp(r'\.(mp4|webm|mov|m4v|m3u8)(\?|$)')
        .hasMatch(url.toLowerCase());
    if (isFile) {
      final src = const HtmlEscape(HtmlEscapeMode.attribute).convert(url);
      await c.loadHtmlString(
          '<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1"><style>html,body{margin:0;background:#000;height:100%}video{width:100%;height:100%;object-fit:contain}</style></head><body><video controls playsinline preload="metadata" src="$src"></video></body></html>');
    } else {
      await c.loadRequest(Uri.parse(url));
    }
  }

  @override
  void initState() {
    super.initState();
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black);
    _load();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: AspectRatio(
            aspectRatio: 16 / 9, child: WebViewWidget(controller: c)),
      );
}

class _QuizCard extends StatefulWidget {
  final Map<String, dynamic> q;
  final int n;
  const _QuizCard({super.key, required this.q, required this.n});
  @override
  State<_QuizCard> createState() => _QuizCardState();
}

class _QuizCardState extends State<_QuizCard> {
  int sel = -1;

  @override
  Widget build(BuildContext context) => _lsBuild(context);
  Widget _lsBuild(BuildContext context) {
    final o = (widget.q['o'] as List? ?? []).map((e) => '$e').toList();
    final a = (widget.q['a'] as num?)?.toInt() ?? 0;
    final e = '${widget.q['e'] ?? ''}';
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD5E3F0))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${widget.n}. ${widget.q['q'] ?? ''}',
            style: _p(15, FontWeight.w600, _ink)),
        const SizedBox(height: 10),
        for (var i = 0; i < o.length; i++)
          GestureDetector(
            onTap: sel >= 0
                ? null
                : () {
                    setState(() => sel = i);
                    LStats.quiz(i == a);
                  },
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: sel < 0
                      ? Colors.white
                      : i == a
                          ? const Color(0xFFDFF5E5)
                          : i == sel
                              ? const Color(0xFFFDE4E4)
                              : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: sel >= 0 && i == a
                          ? _green
                          : sel == i
                              ? const Color(0xFFE5484D)
                              : const Color(0xFFD5E3F0),
                      width: 1.6)),
              child: Text(o[i], style: _p(14, FontWeight.w500, _ink)),
            ),
          ),
        if (sel >= 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
                (sel == a ? tr('Correct. ', 'Sahihi. ') : tr('Not quite. ', 'Si sahihi. ')) + e,
                style: _p(13.5, FontWeight.w500, sel == a ? _green : const Color(0xFFC0392B))),
          ),
      ]),
    );
  }
}

class _PairsCard extends StatelessWidget {
  final List pairs;
  const _PairsCard({required this.pairs});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Color.alphaBlend(ZTheme.accent.value.withAlpha(36), Colors.white), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Key pairs', 'Jozi muhimu'),
              style: _p(15, FontWeight.w700, _ink)),
          const SizedBox(height: 8),
          for (final p in pairs)
            Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text('${(p as List)[0]}  \u2192  ${p[1]}',
                    style: _p(14, FontWeight.w500, _ink))),
        ]),
      );
}


/// Notes paragraph: justified like TIE, or a green italic box for definitions.
Widget _noteText(String text, TextStyle body, bool isDef) {
  if (!isDef) return MathText(text, style: body, align: TextAlign.justify);
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    margin: const EdgeInsets.only(bottom: 6),
    decoration: BoxDecoration(
        color: const Color(0xFFE8F3E3),
        border: Border.all(color: const Color(0xFF9DBA8B)),
        borderRadius: BorderRadius.circular(6)),
    child: MathText(text,
        style: body.copyWith(fontStyle: FontStyle.italic),
        align: TextAlign.left),
  );
}


Widget _labButton(BuildContext context, dynamic k, int i) {
  if (k is! List || k.length < 2) return const SizedBox.shrink();
  final u = '${k[1]}';
  final full = u.startsWith('/') ? 'https://zingapp.alwaysdata.net$u' : u;
  return Padding(
    padding: const EdgeInsets.only(top: 12),
    child: SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: i == 0 ? const Color(0xFF0B78CC) : const Color(0xFF09C39A),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        icon: const Icon(Icons.science_rounded),
        label: Text('${k[0]}', style: _p(16, FontWeight.w700, Colors.white)),
        onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => LabScreen(url: full))),
      ),
    ),
  );
}


/// 3D kwa picha: ufunguo wa server ukiwepo unatumika; vinginevyo kifaa cha kabati kinatambuliwa kutoka maandishi.
Widget _m3dAny(dynamic key, String svg, String hint, Widget child) {
  if (key is String && key.isNotEmpty) return m3dFor(key, child);
  return m3dWrap(svg.isEmpty ? hint : svg, child, hint: hint);
}
