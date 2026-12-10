import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'quick_grade.dart';

const _rc = Color(0xFF56ADE8);

class RevisionScreen extends StatefulWidget {
  final String lid, title;
  const RevisionScreen({super.key, required this.lid, this.title = ''});
  @override
  State<RevisionScreen> createState() => _RevState();
}

class _RevState extends State<RevisionScreen> {
  List<Map<String, dynamic>> qs = [];
  bool loading = true, done = false, busy = false;
  String? err;
  final Map<int, dynamic> ans = {};
  final Map<int, TextEditingController> ctl = {};
  Map<String, dynamic> res = {};

  String get _k => 'rev:${widget.lid}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _f(num x) => x % 1 == 0 ? x.toStringAsFixed(0) : x.toStringAsFixed(1);

  String _n(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}\s.]', unicode: true), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .replaceAll(RegExp(r'^\.+|\.+$'), '');

  Future<void> _load() async {
    final d = await Api.get('/api/rev.php?l=${Uri.encodeComponent(widget.lid)}');
    final l = d['q'];
    if (l is! List || l.isEmpty) {
      if (mounted) {
        setState(() {
          loading = false;
          err = 'No revision questions for this lesson yet, or you are offline and have not opened it before.';
        });
      }
      return;
    }
    qs = l.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_k);
    if (raw != null) {
      try {
        final s = jsonDecode(raw) as Map;
        ((s['a'] as Map?) ?? {}).forEach((k, v) => ans[int.parse('$k')] = v);
        res = Map<String, dynamic>.from((s['r'] as Map?) ?? {});
        done = s['d'] == true;
      } catch (_) {}
    }
    for (var i = 0; i < qs.length; i++) {
      if (qs[i]['t'] != 'mcq') {
        ctl[i] = TextEditingController(text: '${ans[i] ?? ''}');
      }
    }
    if (mounted) setState(() => loading = false);
    if (done) _flush();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_k, jsonEncode({'a': ans.map((k, v) => MapEntry('$k', v)), 'r': res, 'd': done}));
  }

  Future<void> _submit() async {
    setState(() => busy = true);
    for (var i = 0; i < qs.length; i++) {
      final q = qs[i];
      final t = q['t'];
      final u = ans[i];
      final us = '${u ?? ''}'.trim();
      if (t == 'mcq') {
        res['$i'] = {'s': u == q['a'] ? 1 : 0, 'mx': 1, 'st': 'done'};
      } else if (t == 'fill') {
        final acc = (q['a'] is List ? q['a'] as List : [q['a']]).map((x) => _n('$x'));
        res['$i'] = {'s': us.isNotEmpty && acc.contains(_n(us)) ? 1 : 0, 'mx': 1, 'st': 'done'};
      } else {
        final mx = (q['pts'] is num) ? q['pts'] as num : 2;
        res['$i'] = {'s': 0, 'mx': mx, 'st': us.isEmpty ? 'done' : 'pend'};
      }
    }
    done = true;
    await _flush();
    await _save();
    if (mounted) setState(() => busy = false);
    _flush();
  }

  Future<void> _flush() async {
    var ch = false;
    for (var i = 0; i < qs.length; i++) {
      final r = res['$i'];
      if (r is! Map || r['st'] != 'pend') continue;
      final q = qs[i];
      final mx = r['mx'] is num ? r['mx'] as num : 2;
      final g = quickGrade('${ans[i] ?? ''}', '${q['ma'] ?? ''}', mx, question: '${q['q'] ?? ''}');
      res['$i'] = {
        's': g.score,
        'mx': mx,
        'st': 'done',
        'f': g.missing.isEmpty ? '' : 'Missing key points: ${g.missing.take(6).join(', ')}'
      };
      ch = true;
    }
    if (ch) {
      await _save();
      if (mounted) setState(() {});
    }
  }

  Future<void> _reset() async {
    ans.clear();
    res = {};
    done = false;
    for (final c in ctl.values) {
      c.clear();
    }
    final p = await SharedPreferences.getInstance();
    await p.remove(_k);
    if (mounted) setState(() {});
  }

  num get _sc {
    num t = 0;
    res.forEach((k, v) {
      if (v is Map && v['s'] is num) t += v['s'] as num;
    });
    return t;
  }

  num get _mx {
    num t = 0;
    res.forEach((k, v) {
      if (v is Map && v['mx'] is num) t += v['mx'] as num;
    });
    return t;
  }

  Widget _btn(String t, VoidCallback? f) => SizedBox(
      height: 50,
      child: ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: _rc,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          onPressed: f,
          child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))));

  Widget _summary() {
    final pend = res.values.any((v) => v is Map && v['st'] == 'pend');
    return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFFEAF5FD), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Score: ${_f(_sc)} / ${_f(_mx)}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          if (pend)
            const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                    'Some written answers are waiting for internet to be marked. Open this page with internet and they will be marked.',
                    style: TextStyle(fontSize: 13, color: Colors.black54))),
        ]));
  }

  Widget _opt(int i, int j, String text, dynamic correct) {
    final sel = ans[i] == j;
    Color bg = sel ? const Color(0xFFEAF5FD) : const Color(0xFFF4F7FA);
    Color bd = sel ? _rc : Colors.transparent;
    if (done) {
      if (j == correct) {
        bg = const Color(0xFFE3F6E8);
        bd = const Color(0xFF3DAA5C);
      } else if (sel) {
        bg = const Color(0xFFFCE8E6);
        bd = const Color(0xFFE05A4F);
      }
    }
    return GestureDetector(
        onTap: done ? null : () => setState(() => ans[i] = j),
        child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: bd, width: 1.5)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${String.fromCharCode(65 + j)}.  ', style: const TextStyle(fontWeight: FontWeight.w700)),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.35))),
            ])));
  }

  Widget _fb(Map<String, dynamic> q, Map r) {
    final t = q['t'];
    final pend = r['st'] == 'pend';
    final s = r['s'] is num ? r['s'] as num : 0;
    final mx = r['mx'] is num ? r['mx'] as num : 1;
    final ok = !pend && s >= mx;
    String txt;
    if (pend) {
      txt = 'Waiting for internet to be marked...';
    } else if (t == 'mcq') {
      txt = ok ? 'Correct!' : 'Not correct. Answer: ${String.fromCharCode(65 + ((q['a'] as num?)?.toInt() ?? 0))}';
    } else if (t == 'fill') {
      txt = ok ? 'Correct!' : 'Not correct. Answer: ${(q['a'] is List ? q['a'] as List : [q['a']]).join(' / ')}';
    } else {
      txt = 'Marks: ${_f(s)} / ${_f(mx)}';
      if ('${r['f'] ?? ''}'.isNotEmpty) txt += '\n${r['f']}';
      if ('${q['ma'] ?? ''}'.isNotEmpty) txt += '\nModel answer: ${q['ma']}';
    }
    return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(txt,
            style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                color: pend ? Colors.black54 : (ok ? const Color(0xFF2E8B4A) : const Color(0xFFC0463C)))));
  }

  Widget _card(int i) {
    final q = qs[i];
    final t = q['t'];
    final r = res['$i'];
    final sec = '${q['sec'] ?? ''}';
    final showSec = sec.isNotEmpty && (i == 0 || '${qs[i - 1]['sec'] ?? ''}' != sec);
    final kids = <Widget>[
      Text('${i + 1}. ${q['q']}', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600, height: 1.4)),
      const SizedBox(height: 10),
    ];
    if (t == 'mcq') {
      final o = (q['o'] as List?) ?? [];
      for (var j = 0; j < o.length; j++) {
        kids.add(_opt(i, j, '${o[j]}', q['a']));
      }
    } else {
      kids.add(TextField(
          controller: ctl[i],
          enabled: !done,
          minLines: t == 'write' ? 3 : 1,
          maxLines: t == 'write' ? 6 : 1,
          onChanged: (v) => ans[i] = v,
          decoration: InputDecoration(
              hintText: t == 'write' ? 'Write your answer' : 'Your answer',
              filled: true,
              fillColor: const Color(0xFFF4F7FA),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none))));
    }
    if (done && r is Map) kids.add(_fb(q, r));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (showSec)
        Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(sec, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _rc))),
      Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE3EAF1))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: kids)),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.black87),
            title: Text(widget.title.isEmpty ? 'Revision exercise' : widget.title,
                style: const TextStyle(color: Colors.black87, fontSize: 17, fontWeight: FontWeight.w700))),
        body: loading
            ? const Center(child: CircularProgressIndicator(color: _rc))
            : err != null
                ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(err!, textAlign: TextAlign.center)))
                : ListView(
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
                    children: [
                      if (done) _summary(),
                      for (var i = 0; i < qs.length; i++) _card(i),
                      const SizedBox(height: 8),
                      if (!done) _btn(busy ? 'Please wait...' : 'Submit answers', busy ? null : _submit) else _btn('Try again', _reset),
                    ]),
      );
}
