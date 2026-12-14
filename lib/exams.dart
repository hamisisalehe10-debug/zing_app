import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'bottombar.dart';
import 'lang.dart';

const Color _blue = Color(0xFF0B79C7);
const Color _ink = Color(0xFF1B2A41);
const Color _mut = Color(0xFF8A97A6);
const Color _bg = Color(0xFFF1F5FA);

TextStyle _t(double s, FontWeight w, Color c) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

DateTime _utc(String s) => DateTime.parse('${s.replaceFirst(' ', 'T')}Z');
const _mon = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
String _z(int n) => n.toString().padLeft(2, '0');
String _eat(String s) {
  final d = _utc(s).add(const Duration(hours: 3));
  return '${_z(d.day)} ${_mon[d.month - 1]} ${d.year}, ${_z(d.hour)}:${_z(d.minute)}';
}
double _d(dynamic v) => v == null ? 0 : (double.tryParse(v.toString()) ?? 0);
String _n(double x) =>
    x == x.roundToDouble() ? x.toInt().toString() : x.toStringAsFixed(1);

Widget _head(BuildContext c, String title, {Widget? trailing}) => Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(4, 6, 14, 6),
      child: Row(children: [
        IconButton(
            onPressed: () => Navigator.of(c).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded, color: _ink)),
        Expanded(
            child: Text(title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(18, FontWeight.w700, _ink))),
        if (trailing != null) trailing,
      ]),
    );

Widget _msg(IconData i, String t) => Center(
    child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 54, color: _mut),
          const SizedBox(height: 12),
          Text(t,
              textAlign: TextAlign.center,
              style: _t(15, FontWeight.w500, _mut)),
        ])));

class ExamPrefs {
  static Future<int> getForm() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getInt('exam_form') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> setForm(int f) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('exam_form', f);
  }
}

class ExamsScreen extends StatefulWidget {
  const ExamsScreen({super.key});
  @override
  State<ExamsScreen> createState() => _ExamsScreenState();
}

class _ExamsScreenState extends State<ExamsScreen> {
  int _form = 0;
  bool _loading = true;
  String? _err;
  List<Map<String, dynamic>> _ex = [];
  Duration _off = Duration.zero;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _init();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted &&
          _ex.any((e) => _state(e) == 'upcoming' || _state(e) == 'open')) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  DateTime _now() => DateTime.now().toUtc().add(_off);

  String _state(Map<String, dynamic> e) {
    if (e['state'].toString() == 'released') return 'released';
    final n = _now();
    if (n.isBefore(_utc(e['start_at'].toString()))) return 'upcoming';
    if (n.isBefore(_utc(e['lock_at'].toString()))) return 'open';
    return 'closed';
  }

  String _cd(Map<String, dynamic> e) {
    var d = _utc(e['start_at'].toString()).difference(_now());
    if (d.isNegative) d = Duration.zero;
    if (d.inDays >= 1) return '${d.inDays}d ${d.inHours % 24}h';
    final h = d.inHours, m = d.inMinutes % 60, sc = d.inSeconds % 60;
    return h > 0 ? '$h:${_z(m)}:${_z(sc)}' : '${_z(m)}:${_z(sc)}';
  }

  Future<void> _init() async {
    _form = await ExamPrefs.getForm();
    if (_form > 0) Api.post('/api/exams.php?a=setform', {'form': _form});
    if (!mounted) return;
    if (_form > 0) {
      await _load();
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    final d = await Api.get('/api/exams.php?a=list&form=$_form');
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() {
        _loading = false;
        _err = d['error'].toString();
      });
      return;
    }
    final l = (d['exams'] as List?) ?? [];
    _off = _utc(d['now'].toString()).difference(DateTime.now().toUtc());
    setState(() {
      _ex = l.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _loading = false;
    });
  }

  Future<void> _pick(int f) async {
    await ExamPrefs.setForm(f);
    Api.post('/api/exams.php?a=setform', {'form': f});
    refreshAnnouncements();
    if (!mounted) return;
    setState(() => _form = f);
    await _load();
  }

  Future<void> _open(Map<String, dynamic> e) async {
    final id = (e['id'] as num).toInt();
    final title = e['title'].toString();
    final st = _state(e);
    if (st == 'open') {
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ExamTakeScreen(id: id, title: title)));
      if (mounted) _load();
    } else if (st == 'released') {
      await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ExamResultScreen(id: id, title: title)));
    }
  }

  Widget _card(Map<String, dynamic> e) {
    final st = _state(e);
    final started = e['started'] == true;
    final sub = e['submitted'] == true;
    final when = _eat(e['start_at'].toString());
    String chip;
    Color cc;
    String btn;
    bool on = true;
    if (st == 'open') {
      chip = tr('In progress', 'Inaendelea');
      cc = const Color(0xFF12803F);
      btn = sub
          ? tr('Submitted', 'Umewasilisha')
          : (started ? tr('Continue', 'Endelea') : tr('Start exam', 'Anza mtihani'));
      on = !sub;
    } else if (st == 'upcoming') {
      chip = tr('Upcoming', 'Inasubiri');
      cc = const Color(0xFFA86A00);
      btn = tr('Starts in ${_cd(e)}', 'Inaanza baada ya ${_cd(e)}');
      on = false;
    } else if (st == 'released') {
      chip = tr('Results out', 'Matokeo yametoka');
      cc = _blue;
      btn = started ? tr('View results', 'Ona matokeo') : tr('Closed', 'Imefungwa');
      on = started;
    } else {
      chip = tr('Closed', 'Imefungwa');
      cc = const Color(0xFFB42323);
      btn = sub
          ? tr('Submitted \u2013 awaiting results', 'Umewasilisha \u2013 subiri matokeo')
          : tr('Closed', 'Imefungwa');
      on = false;
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Color(0x140B2A5A), blurRadius: 14, offset: Offset(0, 4))
          ]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
              child: Text(e['title'].toString(),
                  style: _t(16, FontWeight.w700, _ink))),
          const SizedBox(width: 8),
          Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: cc.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20)),
              child: Text(chip, style: _t(11.5, FontWeight.w700, cc))),
        ]),
        const SizedBox(height: 6),
        Text('${e['subject']} \u2022 ${tr('Form', 'Kidato')} ${e['form']}',
            style: _t(13, FontWeight.w500, _mut)),
        Text(
            '$when \u2022 ${e['duration_min']} ${tr('min', 'dak')} \u2022 ${tr('Marks', 'Alama')} ${_n(_d(e['total_marks']))}',
            style: _t(12.5, FontWeight.w400, _mut)),
        const SizedBox(height: 12),
        SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: on ? () => _open(e) : null,
              style: ElevatedButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12))),
              child: Text(btn, style: _t(14, FontWeight.w600, on ? Colors.white : _mut)),
            )),
      ]),
    );
  }

  Widget _body() {
    if (_form == 0) {
      return _msg(Icons.school_rounded,
          tr('Choose your form to see its exams.', 'Chagua kidato chako uone mitihani yake.'));
    }
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_err != null) return _msg(Icons.wifi_off_rounded, _err!);
    if (_ex.isEmpty) {
      return _msg(Icons.assignment_outlined,
          tr('No exams for this form yet.', 'Hakuna mtihani kwa kidato hiki bado.'));
    }
    return RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: _ex.length,
            itemBuilder: (_, i) => _card(_ex[i])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _bg,
        bottomNavigationBar: const ZingBottomBar(current: 2),
        body: SafeArea(
            bottom: false,
            child: Column(children: [
              _head(context, tr('Examinations', 'Mitihani')),
              Container(
                  color: Colors.white,
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Wrap(spacing: 8, children: [
                    for (final f in [1, 2, 3, 4])
                      ChoiceChip(
                          label: Text(tr('Form $f', 'Kidato $f')),
                          selected: _form == f,
                          showCheckmark: false,
                          selectedColor: _blue,
                          labelStyle: _t(13, FontWeight.w600,
                              _form == f ? Colors.white : _ink),
                          onSelected: (_) => _pick(f)),
                  ])),
              Expanded(child: _body()),
            ])),
      );
}

class ExamTakeScreen extends StatefulWidget {
  final int id;
  final String title;
  const ExamTakeScreen({super.key, required this.id, required this.title});
  @override
  State<ExamTakeScreen> createState() => _ExamTakeState();
}

class _ExamTakeState extends State<ExamTakeScreen> {
  bool _loading = true, _dirty = false, _sending = false, _done = false;
  String? _err;
  List<Map<String, dynamic>> _qs = [];
  final Map<int, String> _ans = {};
  final Map<int, TextEditingController> _ctl = {};
  DateTime _lock = DateTime.now().toUtc();
  Duration _off = Duration.zero, _left = Duration.zero;
  Timer? _tick, _save;

  int _qid(Map<String, dynamic> q) => (q['id'] as num).toInt();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final d = await Api.post('/api/exams.php?a=start', {'id': widget.id});
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() {
        _loading = false;
        _err = d['error'].toString();
      });
      return;
    }
    _lock = _utc(d['lock_at'].toString());
    _off = _utc(d['now'].toString()).difference(DateTime.now().toUtc());
    _qs = ((d['questions'] as List?) ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final a = d['answers'];
    if (a is Map) {
      a.forEach((k, v) {
        final id = int.tryParse(k.toString());
        if (id != null) _ans[id] = (v ?? '').toString();
      });
    }
    for (final q in _qs) {
      final id = _qid(q);
      _ctl[id] = TextEditingController(text: _ans[id] ?? '');
    }
    _tickNow();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _tickNow());
    _save = Timer.periodic(const Duration(seconds: 15), (_) => _flush());
    setState(() => _loading = false);
  }

  void _tickNow() {
    if (!mounted || _done) return;
    final left = _lock.difference(DateTime.now().toUtc().add(_off));
    setState(() => _left = left);
    if (left.inSeconds <= 0) _finish(auto: true);
  }

  Map<String, String> _payload() =>
      {for (final e in _ans.entries) '${e.key}': e.value};

  Future<void> _flush() async {
    if (!_dirty || _done) return;
    _dirty = false;
    final r = await Api.post(
        '/api/exams.php?a=save', {'exam_id': widget.id, 'answers': _payload()});
    if (r['error'] != null && r['submitted'] != true) _dirty = true;
  }

  Future<void> _confirm() async {
    final n = _ans.values.where((v) => v.trim().isNotEmpty).length;
    final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
              title: Text(tr('Submit exam?', 'Wasilisha mtihani?')),
              content: Text(tr(
                  'You answered $n of ${_qs.length}. You cannot change answers after submitting.',
                  'Umejibu $n kati ya ${_qs.length}. Huwezi kubadilisha majibu baada ya kuwasilisha.')),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr('Cancel', 'Ghairi'))),
                TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(tr('Submit', 'Wasilisha'))),
              ],
            ));
    if (ok == true) _finish();
  }

  Future<void> _finish({bool auto = false}) async {
    if (_sending || _done) return;
    _sending = true;
    final r = await Api.post(
        '/api/exams.php?a=submit', {'exam_id': widget.id, 'answers': _payload()});
    _sending = false;
    if (!mounted) return;
    if (r['submitted'] == true || r['ok'] == true) {
      _done = true;
      _tick?.cancel();
      _save?.cancel();
      await showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (c) => AlertDialog(
                title: Text(tr('Exam submitted', 'Mtihani umewasilishwa')),
                content: Text(auto
                    ? tr('Time is up. Your answers were submitted automatically.',
                        'Muda umeisha. Majibu yako yamewasilishwa kiotomatiki.')
                    : tr('Results will be released after marking.',
                        'Matokeo yatatolewa baada ya kusahihishwa.')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c), child: const Text('OK'))
                ],
              ));
      if (mounted) Navigator.of(context).pop();
    } else if (!auto) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(r['error']?.toString() ??
              tr('Could not submit. Check your connection.',
                  'Imeshindwa kuwasilisha. Angalia mtandao.'))));
    }
  }

  @override
  void dispose() {
    _flush();
    _tick?.cancel();
    _save?.cancel();
    for (final c in _ctl.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _fmt(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
    return h > 0 ? '$h:${_z(m)}:${_z(s)}' : '${_z(m)}:${_z(s)}';
  }

  Widget _pill() {
    final low = _left.inMinutes < 5;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: low ? const Color(0xFFFDE8E8) : const Color(0xFFE6F2FB),
            borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.timer_rounded,
              size: 18, color: low ? const Color(0xFFB42323) : _blue),
          const SizedBox(width: 6),
          Text(_fmt(_left),
              style: _t(14, FontWeight.w700,
                  low ? const Color(0xFFB42323) : _blue)),
        ]));
  }

  Widget _opt(int id, String o) {
    final sel = _ans[id] == o;
    return InkWell(
        onTap: () => setState(() {
              _ans[id] = o;
              _dirty = true;
            }),
        child: Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: sel ? const Color(0xFFE6F2FB) : Colors.white,
                border: Border.all(
                    color: sel ? _blue : const Color(0xFFDBE5F0), width: 1.5),
                borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(sel ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: sel ? _blue : _mut, size: 22),
              const SizedBox(width: 10),
              Expanded(child: Text(o, style: _t(14, FontWeight.w500, _ink))),
            ])));
  }

  Widget _card(int i) {
    final q = _qs[i];
    final id = _qid(q);
    final type = q['type'].toString();
    final opts = ((q['options'] as List?) ?? []).map((e) => e.toString()).toList();
    final sec = q['section'].toString();
    final newSec = i == 0 || _qs[i - 1]['section'].toString() != sec;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (newSec)
        Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Text('${tr('Section', 'Sehemu')} $sec',
                style: _t(15, FontWeight.w700, _blue))),
      Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('${tr('Question', 'Swali')} ${i + 1}',
                  style: _t(12.5, FontWeight.w700, _mut)),
              const Spacer(),
              Text('${_n(_d(q['max_marks']))} ${tr('marks', 'alama')}',
                  style: _t(12.5, FontWeight.w600, _mut)),
            ]),
            const SizedBox(height: 8),
            Text(q['prompt'].toString(), style: _t(15, FontWeight.w500, _ink)),
            if (type == 'mcq') ...opts.map((o) => _opt(id, o)),
            if (type != 'mcq')
              Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextField(
                    controller: _ctl[id],
                    minLines: type == 'write' ? 4 : 1,
                    maxLines: type == 'write' ? 12 : 2,
                    style: _t(14.5, FontWeight.w500, _ink),
                    onChanged: (v) {
                      _ans[id] = v;
                      _dirty = true;
                    },
                    decoration: InputDecoration(
                        hintText: tr('Your answer', 'Jibu lako'),
                        filled: true,
                        fillColor: const Color(0xFFFBFCFE),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFDBE5F0)))),
                  )),
          ])),
    ]);
  }

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_err != null) return _msg(Icons.lock_clock_rounded, _err!);
    return ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _qs.length + 1,
        itemBuilder: (_, i) {
          if (i == _qs.length) {
            return Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: ElevatedButton(
                    onPressed: _sending ? null : _confirm,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    child: Text(tr('Submit exam', 'Wasilisha mtihani'),
                        style: _t(15, FontWeight.w700, Colors.white))));
          }
          return _card(i);
        });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
            child: Column(children: [
          _head(context, widget.title,
              trailing: (_loading || _err != null) ? null : _pill()),
          Expanded(child: _body()),
        ])),
      );
}

class ExamResultScreen extends StatefulWidget {
  final int id;
  final String title;
  const ExamResultScreen({super.key, required this.id, required this.title});
  @override
  State<ExamResultScreen> createState() => _ExamResultState();
}

class _ExamResultState extends State<ExamResultScreen> {
  bool _loading = true;
  String? _err;
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/exams.php?a=result&id=${widget.id}');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (d['error'] != null) {
        _err = d['error'].toString();
      } else {
        _data = d;
      }
    });
  }

  Widget _mark(dynamic verdict, dynamic mark) {
    final v = (verdict ?? '').toString().toLowerCase();
    IconData ic = Icons.remove_circle_outline;
    Color c = _mut;
    if (['correct', 'right', 'tick', '\u2713'].contains(v)) {
      ic = Icons.check_circle_rounded;
      c = const Color(0xFF12803F);
    } else if (['wrong', 'cross', '\u2717', 'x'].contains(v)) {
      ic = Icons.cancel_rounded;
      c = const Color(0xFFB42323);
    } else if (['half', 'partial', '\u00bd'].contains(v)) {
      ic = Icons.adjust_rounded;
      c = const Color(0xFFA86A00);
    }
    return Icon(ic, color: c, size: 24);
  }

  Widget _q(Map<String, dynamic> q) {
    final ans = (q['answer'] ?? '').toString().trim();
    return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _mark(q['verdict'], q['mark']),
            const SizedBox(width: 8),
            Text('${tr('Question', 'Swali')} ${q['qno']}',
                style: _t(12.5, FontWeight.w700, _mut)),
            const Spacer(),
            Text('${_n(_d(q['mark']))} / ${_n(_d(q['max_marks']))}',
                style: _t(14, FontWeight.w700, _ink)),
          ]),
          const SizedBox(height: 8),
          Text(q['prompt'].toString(), style: _t(14.5, FontWeight.w500, _ink)),
          const SizedBox(height: 8),
          Text(ans.isEmpty ? tr('Not answered', 'Hukujibu') : ans,
              style: _t(13.5, FontWeight.w400,
                  ans.isEmpty ? const Color(0xFFB42323) : _mut)),
        ]));
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_err != null) {
      body = _msg(Icons.hourglass_empty_rounded, _err!);
    } else {
      final qs = ((_data['questions'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      final score = _d(_data['score']), total = _d(_data['total_marks']);
      final pct = total > 0 ? (score / total * 100) : 0;
      body = ListView(padding: const EdgeInsets.all(14), children: [
        Container(
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFF0B79C7), Color(0xFF0A4F93)]),
                borderRadius: BorderRadius.circular(20)),
            child: Column(children: [
              Text(tr('Your score', 'Alama zako'),
                  style: _t(13, FontWeight.w500, Colors.white70)),
              const SizedBox(height: 4),
              Text('${_n(score)} / ${_n(total)}',
                  style: _t(36, FontWeight.w800, Colors.white)),
              Text('${pct.toStringAsFixed(0)}%',
                  style: _t(15, FontWeight.w600, Colors.white)),
            ])),
        ...qs.map(_q),
      ]);
    }
    return Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
            child: Column(children: [
          _head(context, widget.title),
          Expanded(child: body),
        ])));
  }
}
