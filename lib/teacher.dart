// HaSwa - mfumo wa walimu (skrini za mwalimu na admin)
import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'geo_picker.dart';

const Map<String, String> kTeacherSubjects = {
  'english': 'English',
  'mathematics': 'Mathematics',
  'historia_maadili': 'Historia ya Tanzania na Maadili',
  'business': 'Business Studies',
  'physics': 'Physics',
  'chemistry': 'Chemistry',
  'biology': 'Biology',
  'kiswahili': 'Kiswahili',
  'islamic': 'Elimu ya Dini ya Kiislamu',
  'geography': 'Geography',
  'history': 'History',
  'computer': 'Computer Science',
};

String _msg(dynamic d, String fb) {
  if (d is Map && d['error'] != null) return d['error'].toString();
  return fb;
}

void _toast(BuildContext c, String m) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
}

String _subjNames(dynamic l) {
  if (l is! List) return '';
  return l.map((e) => kTeacherSubjects[e.toString()] ?? e.toString()).join(', ');
}

Future<String?> _askNote(BuildContext c, String title) async {
  final ctl = TextEditingController();
  final r = await showDialog<String>(
    context: c,
    builder: (dctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctl,
        maxLength: 200,
        decoration: const InputDecoration(hintText: 'Maelezo (si lazima)'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Ghairi')),
        ElevatedButton(onPressed: () => Navigator.pop(dctx, ctl.text.trim()), child: const Text('Endelea')),
      ],
    ),
  );
  ctl.dispose();
  return r;
}

// ---------------------------------------------------------------- HUB

class TeacherHubScreen extends StatefulWidget {
  const TeacherHubScreen({super.key});
  @override
  State<TeacherHubScreen> createState() => _HubState();
}

class _HubState extends State<TeacherHubScreen> {
  Map<String, dynamic>? _me;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final d = await Api.get('/api/teacher.php?a=me');
      if (d is Map && d['ok'] == true) {
        _me = Map<String, dynamic>.from(d);
      } else {
        _error = _msg(d, 'Imeshindwa kupakia');
      }
    } catch (_) {
      _error = 'Hakuna mtandao';
    }
    if (mounted) setState(() => _loading = false);
  }

  void _open(Widget w) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w)).then((_) => _load());
  }

  Widget _card(IconData ic, Color col, String title, String sub) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(ic, color: col, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
              if (sub.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(sub)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _tile(IconData ic, String t, VoidCallback f) {
    return Card(
      child: ListTile(leading: Icon(ic), title: Text(t), trailing: const Icon(Icons.chevron_right), onTap: f),
    );
  }

  List<Widget> _content(Map<String, dynamic> me) {
    final out = <Widget>[];
    final has = me['request'] is Map;
    final Map<String, dynamic> rq = has ? Map<String, dynamic>.from(me['request'] as Map) : <String, dynamic>{};
    final passed = me['passed'] is List
        ? (me['passed'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final avail = <String, bool>{};
    if (me['subjects'] is List) {
      for (final s in me['subjects'] as List) {
        if (s is Map) avail[s['id'].toString()] = s['test'] == true;
      }
    }
    final status = (rq['status'] ?? '').toString();
    final school = (rq['school'] ?? '').toString();
    final subs = rq['subjects'] is List
        ? (rq['subjects'] as List).map((e) => e.toString()).toList()
        : <String>[];

    if (me['is_teacher'] == true) {
      out.add(_card(Icons.verified, Colors.green, 'Mwalimu aliyethibitishwa',
          '$school\nMasomo: ${_subjNames(subs)}'));
      out.add(_tile(Icons.group_add, 'Pendekeza walimu wapya wa shule yako',
          () => _open(const TeacherVouchScreen())));
    } else if (!has) {
      out.add(_card(Icons.school, Colors.blue, 'Wewe ni mwalimu?',
          'Omba beji ya mwalimu uweze kuunda darasa na kuona maendeleo ya wanafunzi wako.'));
      out.add(const SizedBox(height: 8));
      out.add(ElevatedButton(
          onPressed: () => _open(const TeacherApplyScreen()), child: const Text('Omba kuwa mwalimu')));
    } else if (status == 'pending') {
      out.add(_card(Icons.hourglass_top, Colors.orange, 'Ombi lako linakaguliwa',
          '$school\nMapendekezo: ${rq['vouches'] ?? 0}'));
      for (final s in subs) {
        final ok = passed.contains(s);
        final can = avail[s] == true;
        out.add(Card(
          child: ListTile(
            title: Text(kTeacherSubjects[s] ?? s),
            subtitle: Text(ok ? 'Umefaulu mtihani' : (can ? 'Mtihani upo' : 'Mtihani bado haujaandaliwa')),
            trailing: ok
                ? const Icon(Icons.check_circle, color: Colors.green)
                : (can
                    ? ElevatedButton(
                        onPressed: () =>
                            _open(TeacherTestScreen(subject: s, name: kTeacherSubjects[s] ?? s)),
                        child: const Text('Anza'))
                    : null),
          ),
        ));
      }
      out.add(const SizedBox(height: 8));
      out.add(OutlinedButton(
          onPressed: () => _open(TeacherApplyScreen(initial: rq)),
          child: const Text('Rekebisha taarifa za ombi')));
    } else if (status == 'rejected') {
      out.add(_card(Icons.cancel, Colors.red, 'Ombi halikukubaliwa', (rq['note'] ?? '').toString()));
      out.add(const SizedBox(height: 8));
      out.add(ElevatedButton(
          onPressed: () => _open(TeacherApplyScreen(initial: rq)), child: const Text('Tuma ombi upya')));
    } else {
      out.add(_card(Icons.block, Colors.red, 'Beji imeondolewa', 'Wasiliana na admin.'));
    }
    if (me['is_admin'] == true) {
      out.add(const SizedBox(height: 12));
      out.add(_tile(Icons.admin_panel_settings, 'Admin: maombi ya walimu',
          () => _open(const TeacherAdminScreen())));
    }
    return out;
  }

  Widget _body() {
    final kids = <Widget>[];
    if (_loading && _me == null) {
      kids.add(const Padding(
          padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())));
    } else if (_me == null) {
      kids.add(Text(_error.isEmpty ? 'Imeshindwa kupakia' : _error));
      kids.add(const SizedBox(height: 12));
      kids.add(ElevatedButton(onPressed: _load, child: const Text('Jaribu tena')));
    } else {
      kids.addAll(_content(_me!));
    }
    return ListView(padding: const EdgeInsets.all(16), children: kids);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mwalimu')),
      body: RefreshIndicator(onRefresh: _load, child: _body()),
    );
  }
}

// ---------------------------------------------------------------- APPLY

class TeacherApplyScreen extends StatefulWidget {
  final Map<String, dynamic>? initial;
  const TeacherApplyScreen({super.key, this.initial});
  @override
  State<TeacherApplyScreen> createState() => _ApplyState();
}

class _ApplyState extends State<TeacherApplyScreen> {
  final _name = TextEditingController();
  final _emp = TextEditingController();
  String _r = '', _d = '', _s = '';
  final Set<String> _subs = <String>{};
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    if (i != null) {
      _name.text = (i['full_name'] ?? '').toString();
      _emp.text = (i['emp_no'] ?? '').toString();
      _r = (i['region'] ?? '').toString();
      _d = (i['district'] ?? '').toString();
      _s = (i['school'] ?? '').toString();
      if (i['subjects'] is List) {
        for (final s in i['subjects'] as List) {
          _subs.add(s.toString());
        }
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _emp.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_name.text.trim().length < 4) {
      _toast(context, 'Andika jina kamili');
      return;
    }
    if (_r.isEmpty || _d.isEmpty || _s.trim().isEmpty) {
      _toast(context, 'Chagua mkoa, wilaya na shule');
      return;
    }
    if (_subs.isEmpty) {
      _toast(context, 'Chagua angalau somo moja');
      return;
    }
    setState(() => _busy = true);
    dynamic d;
    try {
      d = await Api.post('/api/teacher.php?a=apply', {
        'full_name': _name.text.trim(),
        'region': _r,
        'district': _d,
        'school': _s.trim(),
        'subjects': _subs.toList(),
        'emp_no': _emp.text.trim(),
      });
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (d is Map && d['ok'] == true) {
      _toast(
          context,
          d['school_listed'] == false
              ? 'Ombi limetumwa. Shule yako haipo kwenye orodha, itakaguliwa zaidi.'
              : 'Ombi limetumwa');
      Navigator.pop(context);
    } else {
      _toast(context, _msg(d, 'Imeshindwa kutuma'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Omba kuwa mwalimu')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: 'Jina kamili',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 16),
        GeoPicker(
          region: _r,
          district: _d,
          school: _s,
          onChanged: (r, d, s) {
            _r = r;
            _d = d;
            _s = s;
          },
        ),
        const Text('Masomo unayofundisha (hadi 4)', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: kTeacherSubjects.entries.map((e) {
            return FilterChip(
              label: Text(e.value),
              selected: _subs.contains(e.key),
              onSelected: (v) {
                setState(() {
                  if (v) {
                    if (_subs.length < 4) {
                      _subs.add(e.key);
                    } else {
                      _toast(context, 'Hadi masomo 4');
                    }
                  } else {
                    _subs.remove(e.key);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _emp,
          decoration: InputDecoration(
            labelText: 'Namba ya TSC au check number (si lazima)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Ombi lako litakaguliwa. Unaweza kufanya mtihani wa somo lako na kupendekezwa na mwalimu wa shule yako ili kuharakisha.',
          style: TextStyle(fontSize: 13),
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Tuma ombi'),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- TEST

class TeacherTestScreen extends StatefulWidget {
  final String subject, name;
  const TeacherTestScreen({super.key, required this.subject, required this.name});
  @override
  State<TeacherTestScreen> createState() => _TestState();
}

class _TestState extends State<TeacherTestScreen> {
  bool _loading = true, _sent = false, _busy = false;
  String _error = '';
  int _testId = 0, _deadline = 0, _offset = 0, _left = 0;
  List<Map<String, dynamic>> _qs = [];
  List<int> _ans = [];
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int _localNow() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

  Future<void> _start() async {
    dynamic d;
    try {
      d = await Api.post('/api/teacher.php?a=test_start', {'subject': widget.subject});
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    if (d is Map && d['ok'] == true) {
      _testId = (d['test_id'] as num).toInt();
      _deadline = (d['deadline'] as num).toInt();
      _offset = (d['now'] as num).toInt() - _localNow();
      final raw = (d['questions'] as List);
      _qs = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _ans = List<int>.filled(_qs.length, -1);
      _tick();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    } else {
      _error = _msg(d, 'Imeshindwa kuanza mtihani');
    }
    setState(() => _loading = false);
  }

  void _tick() {
    if (!mounted) return;
    final l = _deadline - (_localNow() + _offset);
    setState(() => _left = l < 0 ? 0 : l);
    if (l <= 0 && !_sent && _qs.isNotEmpty) _submit(auto: true);
  }

  Future<void> _submit({bool auto = false}) async {
    if (_sent) return;
    if (!auto && _ans.contains(-1)) {
      final go = await showDialog<bool>(
        context: context,
        builder: (dctx) => AlertDialog(
          title: const Text('Bado kuna maswali hujajibu'),
          content: const Text('Unataka kutuma majibu sasa?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('Rudi')),
            ElevatedButton(onPressed: () => Navigator.pop(dctx, true), child: const Text('Tuma')),
          ],
        ),
      );
      if (go != true) return;
    }
    if (_sent) return;
    _sent = true;
    _timer?.cancel();
    setState(() => _busy = true);
    dynamic d;
    try {
      d = await Api.post('/api/teacher.php?a=test_submit', {'test_id': _testId, 'answers': _ans});
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    String title, body;
    if (d is Map && d['ok'] == true) {
      final ok = d['passed'] == true;
      title = ok ? 'Hongera, umefaulu' : 'Hujafaulu';
      body = 'Alama: ${d['score']} kati ya ${d['total']}'
          '${ok ? '' : '\nUnaweza kujaribu tena baada ya siku 14.'}';
    } else {
      title = 'Imeshindwa';
      body = _msg(d, 'Jaribu tena baadaye');
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [TextButton(onPressed: () => Navigator.pop(dctx), child: const Text('Sawa'))],
      ),
    );
    if (mounted) Navigator.pop(context);
  }

  String _clock() {
    final m = (_left ~/ 60).toString().padLeft(2, '0');
    final s = (_left % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
          appBar: AppBar(title: Text(widget.name)), body: const Center(child: CircularProgressIndicator()));
    }
    if (_error.isNotEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.name)),
        body: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(_error))),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.name), actions: [
        Center(
          child: Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Text(_clock(),
                style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: _left < 120 ? Colors.red : null)),
          ),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        for (int i = 0; i < _qs.length; i++) _question(i),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _busy ? null : () => _submit(),
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Tuma majibu'),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  Widget _question(int i) {
    final q = _qs[i];
    final ch = (q['choices'] as List).map((e) => e.toString()).toList();
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${i + 1}. ${q['q']}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          for (int j = 0; j < ch.length; j++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(_ans[i] == j ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: _ans[i] == j ? Theme.of(context).colorScheme.primary : null),
              title: Text(ch[j]),
              onTap: () => setState(() => _ans[i] = j),
            ),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- VOUCH

class TeacherVouchScreen extends StatefulWidget {
  const TeacherVouchScreen({super.key});
  @override
  State<TeacherVouchScreen> createState() => _VouchState();
}

class _VouchState extends State<TeacherVouchScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    dynamic d;
    try {
      d = await Api.get('/api/teacher.php?a=pending_vouch');
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    if (d is Map && d['ok'] == true) {
      _items = (d['items'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _error = '';
    } else {
      _error = _msg(d, 'Imeshindwa kupakia');
    }
    setState(() => _loading = false);
  }

  Future<void> _vouch(Map<String, dynamic> it) async {
    dynamic d;
    try {
      d = await Api.post('/api/teacher.php?a=vouch', {'request_id': it['id']});
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    if (d is Map && d['ok'] == true) {
      _toast(context, 'Umempendekeza');
      _load();
    } else {
      _toast(context, _msg(d, 'Imeshindwa'));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error.isNotEmpty) {
      body = Center(child: Text(_error));
    } else if (_items.isEmpty) {
      body = const Center(child: Text('Hakuna maombi mapya ya shule yako'));
    } else {
      body = ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Pendekeza tu mtu unayemjua kuwa mwalimu wa shule yako.'),
        const SizedBox(height: 10),
        for (final it in _items)
          Card(
            child: ListTile(
              title: Text((it['name'] ?? '').toString()),
              subtitle: Text(_subjNames(it['subjects'])),
              trailing: it['vouched'] == true
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : ElevatedButton(onPressed: () => _vouch(it), child: const Text('Pendekeza')),
            ),
          ),
      ]);
    }
    return Scaffold(appBar: AppBar(title: const Text('Pendekeza walimu')), body: body);
  }
}

// ---------------------------------------------------------------- ADMIN

class TeacherAdminScreen extends StatelessWidget {
  const TeacherAdminScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Maombi ya walimu'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Yanasubiri'),
            Tab(text: 'Waliothibitishwa'),
            Tab(text: 'Yaliyokataliwa'),
          ]),
        ),
        body: const TabBarView(children: [
          _AdminList(status: 'pending'),
          _AdminList(status: 'approved'),
          _AdminList(status: 'rejected'),
        ]),
      ),
    );
  }
}

class _AdminList extends StatefulWidget {
  final String status;
  const _AdminList({required this.status});
  @override
  State<_AdminList> createState() => _AdminListState();
}

class _AdminListState extends State<_AdminList> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    dynamic d;
    try {
      d = await Api.get('/api/teacher.php?a=admin_list&status=${widget.status}');
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    if (d is Map && d['ok'] == true) {
      _items = (d['items'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _error = '';
    } else {
      _error = _msg(d, 'Imeshindwa kupakia');
    }
    setState(() => _loading = false);
  }

  Future<void> _decide(Map<String, dynamic> it, String dec) async {
    final note = await _askNote(context, dec == 'approve' ? 'Idhinisha mwalimu huyu?' : 'Kataa ombi hili?');
    if (note == null || !mounted) return;
    dynamic d;
    try {
      d = await Api.post('/api/teacher.php?a=admin_decide', {'id': it['id'], 'decision': dec, 'note': note});
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    if (d is Map && d['ok'] == true) {
      _toast(context, 'Imefanyika');
      _load();
    } else {
      _toast(context, _msg(d, 'Imeshindwa'));
    }
  }

  Future<void> _revoke(Map<String, dynamic> it) async {
    final note = await _askNote(context, 'Ondoa beji ya mwalimu huyu?');
    if (note == null || !mounted) return;
    dynamic d;
    try {
      d = await Api.post('/api/teacher.php?a=admin_revoke', {'user_id': it['user_id'], 'note': note});
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    if (d is Map && d['ok'] == true) {
      _toast(context, 'Beji imeondolewa');
      _load();
    } else {
      _toast(context, _msg(d, 'Imeshindwa'));
    }
  }

  Widget _card(Map<String, dynamic> it) {
    final passed = _subjNames(it['passed']);
    final vouchers = it['vouchers'] is List ? (it['vouchers'] as List).join(', ') : '';
    final emp = (it['emp_no'] ?? '').toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((it['name'] ?? '').toString(), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          Text('${it['account'] ?? ''} - ${it['email'] ?? ''}', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 8),
          Text('${it['school']}\n${it['district']}, ${it['region']}'),
          if (it['school_listed'] == false)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text('Shule haipo kwenye orodha', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 6),
          Text('Masomo: ${_subjNames(it['subjects'])}'),
          Text('Mtihani: ${passed.isEmpty ? 'hakuna' : passed}'),
          Text('Mapendekezo: ${vouchers.isEmpty ? 'hakuna' : vouchers}'),
          if (emp.isNotEmpty) Text('Namba ya kazi: $emp'),
          if ((it['note'] ?? '').toString().isNotEmpty) Text('Maelezo: ${it['note']}'),
          if (widget.status == 'approved') Text('Ngazi ya uthibitisho: ${it['level']} kati ya 3'),
          const SizedBox(height: 8),
          if (widget.status == 'pending')
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => _decide(it, 'reject'), child: const Text('Kataa')),
              const SizedBox(width: 8),
              ElevatedButton(onPressed: () => _decide(it, 'approve'), child: const Text('Idhinisha')),
            ]),
          if (widget.status == 'approved')
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(onPressed: () => _revoke(it), child: const Text('Ondoa beji')),
            ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error.isNotEmpty) return Center(child: Text(_error));
    if (_items.isEmpty) return const Center(child: Text('Hakuna'));
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(padding: const EdgeInsets.all(16), children: [for (final it in _items) _card(it)]),
    );
  }
}
