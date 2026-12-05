import 'ls_scale.dart';
import 'm3d.dart';
import 'package:flutter/material.dart';
import 'stats.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'speak.dart';
import 'zing_video.dart';
import 'unitdone.dart';
import 'mathtext.dart';

const _pal = [Color(0xFF1CB0F6), Color(0xFFFF9600), Color(0xFFA560E8), Color(0xFF08C49A), Color(0xFFFF4B4B), Color(0xFFFFC800)];
const _green = Color(0xFF58CC02);
const _red = Color(0xFFFF4B4B);
const _grey = Color(0xFF777777);

TextStyle _ts(double s, {FontWeight w = FontWeight.w700, Color c = const Color(0xFF3C3C3C)}) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

class LessonScreen extends StatefulWidget {
  final String subject, lessonId;
  const LessonScreen({super.key, required this.subject, required this.lessonId});
  @override
  State<LessonScreen> createState() => _LessonState();
}

class _LessonState extends State<LessonScreen> {
  List<Map<String, dynamic>> steps = [];
  String win = '';
  String? nextId;
  bool loading = true, busy = false, done = false, failed = false, finishing = false;
  String err = '';
  int i = 0, hearts = 5, right = 0, qn = 0, sel = -1, selL = 0, ansIdx = -1;
  List<String?> m = [];
  List<bool> good = [];
  String fb = '', fbHead = '', fbText = '';
  Map<String, dynamic> res = {};
  bool shared = false;

  @override
  void initState() {
    super.initState();
    LStats.openLesson(widget.subject, widget.lessonId);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true; err = ''; done = false; failed = false; i = 0; hearts = 5; right = 0;
    });
    final d = await Api.get('/api/lessonjson.php?s=${Uri.encodeComponent(widget.subject)}&l=${Uri.encodeComponent(widget.lessonId)}');
    if (!mounted) return;
    if (d['error'] != null || d['steps'] is! List || (d['steps'] as List).isEmpty) {
      setState(() {
        loading = false;
        err = (d['error'] ?? 'Could not load this lesson.').toString();
      });
      return;
    }
    setState(() {
      steps = (d['steps'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      win = (d['win'] ?? '').toString();
      nextId = d['next']?.toString();
      qn = steps.where((s) => s['t'] == 'mcq' || s['t'] == 'tf' || s['t'] == 'match').length;
      loading = false;
      _enter();
    });
  }

  void _enter() {
    sel = -1; selL = 0; fb = ''; fbHead = ''; fbText = ''; busy = false; ansIdx = -1; good = [];
    if (i < steps.length && steps[i]['t'] == 'match') {
      m = List<String?>.filled((steps[i]['L'] as List).length, null);
    }
  }

  Future<void> _check() async {
    if (busy) return;
    final s = steps[i];
    final isM = s['t'] == 'match';
    setState(() => busy = true);
    final d = await Api.post('/api/lq.php', {'l': widget.lessonId, 's': widget.subject, 'i': i, 'c': isM ? m : sel});
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() { busy = false; fb = 'err'; fbHead = 'Oops'; fbText = d['error'].toString(); });
      return;
    }
    final ok = d['correct'] == true;
    LStats.quiz(ok);
    var txt = (d['e'] ?? '').toString();
    var head = ok ? 'Great job!' : 'Not quite';
    if (isM) {
      final ans = (d['answer'] as List).map((e) => e.toString()).toList();
      final lefts = (s['L'] as List).map((e) => e.toString()).toList();
      good = [for (var k = 0; k < ans.length; k++) m[k] == ans[k]];
      if (!ok) {
        final parts = <String>[];
        for (var k = 0; k < lefts.length; k++) {
          parts.add(lefts[k] + ' = ' + ans[k]);
        }
        txt = parts.join('; ') + '. ' + txt;
      }
    } else {
      final a = (d['answer'] as num).toInt();
      ansIdx = a;
      if (!ok) head = 'Correct answer: ${(s['o'] as List)[a]}';
    }
    setState(() {
      hearts = (d['hearts'] as num?)?.toInt() ?? hearts;
      if (ok) right++;
      fb = ok ? 'ok' : 'no';
      fbHead = head;
      fbText = txt;
      busy = false;
    });
  }

  void _cont() {
    if (fb == 'no' && hearts < 1) {
      setState(() => failed = true);
      return;
    }
    _next();
  }

  void _next() {
    if (i + 1 >= steps.length) {
      _finish();
      return;
    }
    setState(() { i++; _enter(); });
  }

  Future<void> _finish() async {
    setState(() => finishing = true);
    final d = await Api.post('/api/lc.php', {'l': widget.lessonId, 's': widget.subject});
    if (!mounted) return;
    setState(() {
      finishing = false;
      done = true;
      res = d['error'] != null ? {'gained': 0, 'stars': 0} : d;
    });
  }

  Future<void> _share() async {
    final d = await Api.post('/api/feed.php?a=post', {'body': '', 'lesson_id': widget.lessonId});
    if (!mounted) return;
    if (d['error'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(d['error'].toString())));
      return;
    }
    setState(() => shared = true);
  }

  bool _celebrated = false;

  Future<void> _goNext() async {
    if (!_celebrated) {
      _celebrated = true;
      await maybeCelebrateUnit(context, widget.lessonId, win: win);
      if (!mounted) return;
    }
    _goNextInner();
  }

  void _goNextInner() {
    if (nextId == null) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => LessonScreen(subject: widget.subject, lessonId: nextId!)));
  }

  void _pickRight(String t) {
    if (fb != '' || selL < 0) return;
    setState(() {
      final prev = m.indexOf(t);
      if (prev > -1) m[prev] = null;
      m[selL] = t;
      var nx = -1;
      for (var q = 1; q <= m.length; q++) {
        final z = (selL + q) % m.length;
        if (m[z] == null) { nx = z; break; }
      }
      selL = nx;
    });
  }

  Widget _svg(String svg, double h) => svg.isEmpty
      ? const SizedBox.shrink()
      : m3dWrap(svg, SizedBox(height: h, child: SvgPicture.string(svg, fit: BoxFit.contain)));

  Widget _opt(String text, String st, VoidCallback? onTap, {String sub = '', Color? accent}) {
    Color bc = const Color(0xFFE5E5E5), bg = Colors.white;
    if (st == 'sel') { bc = ZTheme.accent.value; bg = Color.alphaBlend(ZTheme.accent.value.withAlpha(36), Colors.white); }
    if (st == 'good') { bc = _green; bg = const Color(0xFFD7FFB8); }
    if (st == 'bad') { bc = _red; bg = const Color(0xFFFFDFE0); }
    if (accent != null && st == '') bc = accent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: bg, border: Border.all(color: bc, width: 2), borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            MathText(text, style: _ts(17, w: FontWeight.w800)),
            if (sub.isNotEmpty) MathText(sub, style: _ts(13, c: _grey)),
          ]),
        ),
      ),
    );
  }

  String _spoken(Map<String, dynamic> s) {
    final b = StringBuffer('${s['title'] ?? ''}. ${s['text'] ?? ''}');
    final it = s['items'] is List ? s['items'] as List : const [];
    for (final x in it) {
      if (x is List && x.length >= 2) b.write(' ${x[0]}, ${x[1]}.');
    }
    return b.toString();
  }

  Widget _infoView(Map<String, dynamic> s) {
    final items = s['items'] is List ? s['items'] as List : const [];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Center(child: _svg((s['svg'] ?? '').toString(), s['fg'] != null ? 230 : 200)),
      const SizedBox(height: 14),
      if (i == 0) ZingVideo(key: ValueKey('zv-${widget.lessonId}'), lessonId: widget.lessonId),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: MathText((s['title'] ?? '').toString(), style: _ts(26, w: FontWeight.w900))),
        const SizedBox(width: 10),
        SpeakButton(key: ValueKey('sp$i'), lessonId: widget.lessonId, index: i, text: _spoken(s)),
      ]),
      const SizedBox(height: 8),
      MathText((s['text'] ?? '').toString(), style: _ts(18, w: FontWeight.w600).copyWith(height: 1.4)),
      for (var k = 0; k < items.length; k++)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 13, backgroundColor: _pal[k % 6], child: Text('${k + 1}', style: _ts(13, w: FontWeight.w900, c: Colors.white))),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(TextSpan(children: [
                ...mathSpans((items[k] as List)[0].toString(), _ts(17, w: FontWeight.w900)),
                ...mathSpans(' \u2013 ${(items[k] as List)[1]}', _ts(17, w: FontWeight.w600)),
              ])),
            ),
          ]),
        ),
    ]);
  }

  Widget _quizView(Map<String, dynamic> s) {
    final o = (s['o'] as List).map((e) => e.toString()).toList();
    final checked = fb == 'ok' || fb == 'no';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      MathText((s['q'] ?? '').toString(), style: _ts(22, w: FontWeight.w900)),
      const SizedBox(height: 16),
      for (var k = 0; k < o.length; k++)
        _opt(o[k], checked ? (k == ansIdx ? 'good' : (k == sel ? 'bad' : '')) : (k == sel ? 'sel' : ''),
            checked ? null : () => setState(() => sel = k)),
    ]);
  }

  Widget _matchView(Map<String, dynamic> s) {
    final lefts = (s['L'] as List).map((e) => e.toString()).toList();
    final rights = (s['R'] as List).map((e) => e.toString()).toList();
    final checked = fb == 'ok' || fb == 'no';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      MathText((s['q'] ?? '').toString(), style: _ts(22, w: FontWeight.w900)),
      const SizedBox(height: 6),
      Text('Tap a word on the left, then tap its match on the right.', style: _ts(14, c: _grey)),
      const SizedBox(height: 14),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(children: [
            for (var k = 0; k < lefts.length; k++)
              _opt(lefts[k], checked ? (good[k] ? 'good' : 'bad') : (selL == k ? 'sel' : ''),
                  checked ? null : () => setState(() => selL = k),
                  sub: m.length > k ? (m[k] ?? '') : '',
                  accent: m.length > k && m[k] != null ? _pal[k % 6] : null),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(children: [
            for (final t in rights)
              _opt(t, '', checked ? null : () => _pickRight(t),
                  accent: m.indexOf(t) > -1 ? _pal[m.indexOf(t) % 6] : null),
          ]),
        ),
      ]),
    ]);
  }

  Widget _stat(String big, String small, Color c) => Container(
        width: 130,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(border: Border.all(color: c, width: 2), borderRadius: BorderRadius.circular(16)),
        child: Column(children: [
          Text(big, style: _ts(24, w: FontWeight.w900, c: c)),
          Text(small, style: _ts(14, c: c)),
        ]),
      );

  Widget _result() {
    final stars = (res['stars'] as num?)?.toInt() ?? 0;
    final gained = (res['gained'] as num?)?.toInt() ?? 0;
    final pct = qn == 0 ? 0 : (right * 100 / qn).round();
    return Column(children: [
      const SizedBox(height: 10),
      _svg(win, 200),
      const SizedBox(height: 10),
      Text('Lesson complete!', style: _ts(28, w: FontWeight.w900, c: const Color(0xFFFFB400))),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var k = 1; k <= 3; k++)
          Icon(Icons.star_rounded, size: 52, color: k <= stars ? const Color(0xFFFFC800) : const Color(0xFFE5E5E5)),
      ]),
      const SizedBox(height: 20),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        _stat('+$gained', 'XP earned', const Color(0xFFFFB400)),
        const SizedBox(width: 16),
        _stat('$pct%', 'Correct', _green),
      ]),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: shared ? null : _share,
        icon: Icon(shared ? Icons.check_rounded : Icons.public_rounded),
        label: Text(shared ? 'Shared to Zing World' : 'Share to Zing World'),
      ),
    ]);
  }

  Widget _fail() => Column(children: [
        const SizedBox(height: 60),
        const Icon(Icons.heart_broken, size: 90, color: _red),
        const SizedBox(height: 16),
        Text('Out of hearts', style: _ts(28, w: FontWeight.w900)),
        const SizedBox(height: 8),
        Text('Take a breath, review the lesson and try again.', textAlign: TextAlign.center, style: _ts(17, w: FontWeight.w600)),
      ]);

  Widget _step() {
    final s = steps[i];
    final t = s['t'];
    if (t == 'story' || t == 'teach') return _infoView(s);
    if (t == 'match') return _matchView(s);
    return _quizView(s);
  }

  Widget _body() {
    if (loading || finishing) return const Center(child: CircularProgressIndicator());
    if (err.isNotEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(err, textAlign: TextAlign.center, style: _ts(17)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _load, child: const Text('Retry')),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Close')),
          ]),
        ),
      );
    }
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
        child: Row(children: [
          IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, size: 30, color: Color(0xFFAFAFAF))),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                  value: done ? 1.0 : i / steps.length,
                  minHeight: 14,
                  backgroundColor: const Color(0xFFE5E5E5),
                  color: _green),
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.favorite, color: _red, size: 26),
          const SizedBox(width: 4),
          Text('$hearts', style: _ts(18, w: FontWeight.w900, c: _red)),
        ]),
      ),
      Expanded(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: failed ? _fail() : (done ? _result() : _step()),
        ),
      ),
    ]);
  }

  Widget? _bottom() {
    if (loading || finishing || err.isNotEmpty || steps.isEmpty) return null;
    String label = 'Continue', head = '', text = '', mode = '';
    bool on = true;
    VoidCallback fn = _next;
    if (failed) {
      label = 'Try again'; fn = _load;
    } else if (done) {
      label = nextId != null ? 'Next level' : 'Continue'; fn = _goNext;
    } else if (fb == 'ok' || fb == 'no') {
      mode = fb; head = fbHead; text = fbText; fn = _cont;
    } else if (fb == 'err') {
      mode = 'no'; head = fbHead; text = fbText; label = 'Retry';
      fn = () => setState(() => fb = '');
    } else if (steps[i]['t'] == 'story' || steps[i]['t'] == 'teach') {
      fn = _next;
    } else {
      label = 'Check';
      on = steps[i]['t'] == 'match' ? m.every((x) => x != null) : sel >= 0;
      fn = _check;
    }
    if (busy) on = false;
    final tc = mode == 'ok' ? const Color(0xFF3F9A00) : const Color(0xFFD33131);
    return Container(
      color: mode == 'ok' ? const Color(0xFFD7FFB8) : (mode == 'no' ? const Color(0xFFFFDFE0) : Colors.white),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (head.isNotEmpty) MathText(head, style: _ts(20, w: FontWeight.w900, c: tc)),
          if (text.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 4), child: MathText(text, style: _ts(15, c: tc))),
          if (head.isNotEmpty || text.isNotEmpty) const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: on ? fn : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: mode == 'no' ? _red : _green,
                disabledBackgroundColor: const Color(0xFFE5E5E5),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(label.toUpperCase(), style: _ts(16, w: FontWeight.w900, c: Colors.white)),
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LsScale(k: 1.1, child: _lsB(context));
  Widget _lsB(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(child: _body()),
        bottomNavigationBar: _bottom(),
      );
}
