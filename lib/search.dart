import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'lang.dart';
import 'lesson.dart';
import 'topic.dart';
import 'za.dart';

const Color _sb = Color(0xFF0B79C7);
const Color _si = Color(0xFF1B2A41);
const Color _sm = Color(0xFF8A97A6);

TextStyle _st(double s, FontWeight w, Color c) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

class ZSearchScreen extends StatefulWidget {
  const ZSearchScreen({super.key});
  @override
  State<ZSearchScreen> createState() => _ZSearchState();
}

class _ZSearchState extends State<ZSearchScreen> {
  final _ctl = TextEditingController();
  Timer? _deb;
  String _q = '';
  bool _loading = false;
  String? _err;
  List<Map<String, dynamic>> _res = [];
  int _seq = 0;

  @override
  void dispose() {
    _deb?.cancel();
    _ctl.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _deb?.cancel();
    final q = v.trim();
    setState(() => _q = q);
    if (q.length < 2) {
      setState(() {
        _res = [];
        _loading = false;
        _err = null;
      });
      return;
    }
    _deb = Timer(const Duration(milliseconds: 350), () => _run(q));
  }

  Future<void> _run(String q) async {
    final my = ++_seq;
    setState(() {
      _loading = true;
      _err = null;
    });
    final d = await Api.get('/api/search.php?q=${Uri.encodeComponent(q)}');
    if (!mounted || my != _seq) return;
    if (d['error'] != null) {
      setState(() {
        _loading = false;
        _err = tr('Search is unavailable. Try again.',
            'Utafutaji haupatikani. Jaribu tena.');
      });
      return;
    }
    final l = (d['results'] as List?) ?? [];
    setState(() {
      _res = l.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _loading = false;
    });
  }

  Future<void> _openLesson(String id) async {
    if (id.isEmpty) return;
    final sub = id.split('-').first;
    final nav = Navigator.of(context);
    final r = await Api.get('/api/lessontopic.php?l=${Uri.encodeComponent(id)}');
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

  List<InlineSpan> _hl(String s, TextStyle base) {
    final out = <InlineSpan>[];
    final re = RegExp('«([^»]*)»');
    var i = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start)));
      out.add(TextSpan(
          text: m.group(1),
          style: base.copyWith(fontWeight: FontWeight.w700, color: _sb)));
      i = m.end;
    }
    if (i < s.length) out.add(TextSpan(text: s.substring(i)));
    return out;
  }

  Widget _ai() => Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ZaScreen(initialQ: _q))),
          child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF0B79C7), Color(0xFF0A4F93)]),
                  borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                const Icon(Icons.auto_awesome_rounded,
                    color: Colors.white, size: 28),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(tr('Ask HaSwa AI', 'Uliza HaSwa AI'),
                          style: _st(15, FontWeight.w700, Colors.white)),
                      Text('\u201c$_q\u201d',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _st(12.5, FontWeight.w400, Colors.white70)),
                    ])),
                const Icon(Icons.arrow_forward_rounded, color: Colors.white),
              ]))));

  Widget _item(Map<String, dynamic> r) {
    final type = r['type'].toString();
    final lesson = (r['lesson'] ?? '').toString();
    final subj = (r['subject'] ?? '').toString();
    final title = (r['title'] ?? '').toString();
    final text = (r['text'] ?? '').toString();
    final base = _st(13, FontWeight.w400, _sm);
    IconData ic = Icons.menu_book_rounded;
    if (type == 'media') {
      ic = (r['kind'] ?? '') == 'glb'
          ? Icons.view_in_ar_rounded
          : Icons.image_rounded;
    } else if (type == 'question') {
      ic = Icons.quiz_rounded;
    }
    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: lesson.isEmpty ? null : () => _openLesson(lesson),
            child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16)),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              color: const Color(0xFFE6F2FB),
                              borderRadius: BorderRadius.circular(12)),
                          child: Icon(ic, color: _sb, size: 22)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            if (title.isNotEmpty)
                              Text(title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: _st(14.5, FontWeight.w700, _si)),
                            if (text.isNotEmpty)
                              Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text.rich(
                                      TextSpan(style: base, children: _hl(text, base)),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis)),
                            if (subj.isNotEmpty)
                              Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(subj,
                                      style: _st(11.5, FontWeight.w600, _sb))),
                          ])),
                      if (lesson.isNotEmpty)
                        const Icon(Icons.chevron_right_rounded, color: _sm),
                    ]))));
  }

  Widget _group(String label, String type) {
    final l = _res.where((e) => e['type'] == type).toList();
    if (l.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
          child: Text(label, style: _st(13, FontWeight.w700, _sm))),
      ...l.map(_item),
    ]);
  }

  Widget _body() {
    if (_q.length < 2) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.search_rounded, size: 56, color: _sm),
                const SizedBox(height: 12),
                Text(
                    tr('Search lessons, pictures, 3D models and revision questions.',
                        'Tafuta masomo, picha, 3D na maswali ya revision.'),
                    textAlign: TextAlign.center,
                    style: _st(14.5, FontWeight.w500, _sm)),
              ])));
    }
    return ListView(padding: const EdgeInsets.all(14), children: [
      _ai(),
      if (_loading) const Center(child: Padding(padding: EdgeInsets.all(18), child: CircularProgressIndicator())),
      if (_err != null)
        Padding(
            padding: const EdgeInsets.all(12),
            child: Text(_err!, style: _st(14, FontWeight.w500, _sm))),
      if (!_loading && _err == null && _res.isEmpty)
        Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
                tr('No results. Try the AI above.', 'Hakuna matokeo. Jaribu AI hapo juu.'),
                style: _st(14, FontWeight.w500, _sm))),
      _group(tr('Notes', 'Maelezo'), 'note'),
      _group(tr('Pictures & 3D', 'Picha na 3D'), 'media'),
      _group(tr('Revision questions', 'Maswali ya revision'), 'question'),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF1F5FA),
        body: SafeArea(
            child: Column(children: [
          Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(4, 6, 14, 10),
              child: Row(children: [
                IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: _si)),
                Expanded(
                    child: TextField(
                  controller: _ctl,
                  autofocus: true,
                  onChanged: _changed,
                  textInputAction: TextInputAction.search,
                  style: _st(15, FontWeight.w500, _si),
                  decoration: InputDecoration(
                      hintText: tr('Search Zing\u2026', 'Tafuta kwenye Zing\u2026'),
                      filled: true,
                      fillColor: const Color(0xFFF1F5FA),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      suffixIcon: _q.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close_rounded, size: 20),
                              onPressed: () {
                                _ctl.clear();
                                _changed('');
                              }),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none)),
                )),
              ])),
          Expanded(child: _body()),
        ])),
      );
}
