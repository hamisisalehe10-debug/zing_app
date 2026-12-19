// HaSwa - madarasa ya shule
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'teacher.dart';

String _em(dynamic d, String fb) {
  if (d is Map && d['error'] != null) return d['error'].toString();
  return fb;
}

void _sn(BuildContext c, String m) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
}

List<Map<String, dynamic>> _lm(dynamic v) {
  if (v is! List) return <Map<String, dynamic>>[];
  return v.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}

String _day(int secs) {
  final d = DateTime.fromMillisecondsSinceEpoch(secs * 1000);
  return '${d.day}/${d.month}/${d.year}';
}

Future<bool> _confirm(BuildContext c, String title) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (dctx) => AlertDialog(
      title: Text(title),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('Hapana')),
        ElevatedButton(onPressed: () => Navigator.pop(dctx, true), child: const Text('Ndiyo')),
      ],
    ),
  );
  return r == true;
}

Future<dynamic> _call(String path, [Map<String, dynamic>? body]) async {
  try {
    return body == null ? await Api.get(path) : await Api.post(path, body);
  } catch (_) {
    return null;
  }
}

// ---------------------------------------------------------------- ORODHA

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});
  @override
  State<ClassesScreen> createState() => _ClassesState();
}

class _ClassesState extends State<ClassesScreen> {
  Map<String, dynamic>? _d;
  bool _loading = true, _busy = false;
  String _err = '';
  final _code = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await _call('/api/classes.php?a=mine');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (r is Map && r['ok'] == true) {
        _d = Map<String, dynamic>.from(r);
        _err = '';
      } else {
        _err = _em(r, 'Imeshindwa kupakia');
      }
    });
  }

  void _open(Widget w) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w)).then((_) => _load());
  }

  Future<void> _create() async {
    final subs = _d?['teacher_subjects'] is List
        ? (_d!['teacher_subjects'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final nameCtl = TextEditingController();
    String subj = subs.isNotEmpty ? subs.first : '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dctx) => StatefulBuilder(
        builder: (dctx2, setS) => AlertDialog(
          title: const Text('Unda darasa'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: nameCtl,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Jina la darasa (mf. Form 3A Physics)'),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final s in subs)
                ChoiceChip(
                  label: Text(kTeacherSubjects[s] ?? s),
                  selected: subj == s,
                  onSelected: (_) => setS(() => subj = s),
                ),
            ]),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('Ghairi')),
            ElevatedButton(onPressed: () => Navigator.pop(dctx, true), child: const Text('Unda')),
          ],
        ),
      ),
    );
    final name = nameCtl.text.trim();
    nameCtl.dispose();
    if (ok != true || !mounted) return;
    final r = await _call('/api/classes.php?a=create', {'name': name, 'subject': subj});
    if (!mounted) return;
    if (r is Map && r['ok'] == true) {
      _sn(context, 'Darasa limeundwa');
      _load();
    } else {
      _sn(context, _em(r, 'Imeshindwa'));
    }
  }

  Future<void> _join() async {
    if (_code.text.trim().isEmpty) {
      _sn(context, 'Andika msimbo wa darasa');
      return;
    }
    setState(() => _busy = true);
    final r = await _call('/api/classes.php?a=join', {'code': _code.text.trim()});
    if (!mounted) return;
    setState(() => _busy = false);
    if (r is Map && r['ok'] == true) {
      _sn(context, 'Ombi limetumwa kwa mwalimu');
      _code.clear();
      _load();
    } else {
      _sn(context, _em(r, 'Imeshindwa'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final kids = <Widget>[];
    if (_loading && d == null) {
      kids.add(const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())));
    } else if (d == null) {
      kids.add(Text(_err.isEmpty ? 'Imeshindwa kupakia' : _err));
      kids.add(const SizedBox(height: 12));
      kids.add(ElevatedButton(onPressed: _load, child: const Text('Jaribu tena')));
    } else {
      if (d['is_teacher'] == true) {
        final mine = _lm(d['classes']);
        kids.add(Row(children: [
          const Expanded(child: Text('Madarasa yangu', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          ElevatedButton.icon(onPressed: _create, icon: const Icon(Icons.add), label: const Text('Unda darasa')),
        ]));
        if (mine.isEmpty) kids.add(const Padding(padding: EdgeInsets.all(12), child: Text('Bado hujaunda darasa.')));
        for (final c in mine) {
          final p = (c['pending'] as num?)?.toInt() ?? 0;
          kids.add(Card(
            child: ListTile(
              title: Text('${c['name']}'),
              subtitle: Text('${kTeacherSubjects[c['subject']] ?? c['subject']} - wanafunzi ${c['students']}'
                  '${p > 0 ? ' - wanasubiri $p' : ''}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(ClassTeacherScreen(id: (c['id'] as num).toInt(), name: '${c['name']}')),
            ),
          ));
        }
        kids.add(const SizedBox(height: 16));
      }
      final joined = _lm(d['joined']);
      kids.add(const Text('Madarasa ninayosoma', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)));
      if (joined.isEmpty) kids.add(const Padding(padding: EdgeInsets.all(12), child: Text('Bado hujajiunga na darasa.')));
      for (final c in joined) {
        final ok = c['status'] == 'approved';
        kids.add(Card(
          child: ListTile(
            title: Text('${c['name']}'),
            subtitle: Text('${kTeacherSubjects[c['subject']] ?? c['subject']} - ${c['teacher']}'
                '${ok ? '' : '\nInasubiri idhini ya mwalimu'}'),
            trailing: ok ? const Icon(Icons.chevron_right) : const Icon(Icons.hourglass_top, color: Colors.orange),
            onTap: ok ? () => _open(ClassStudentScreen(id: (c['id'] as num).toInt())) : null,
          ),
        ));
      }
      kids.add(const SizedBox(height: 16));
      kids.add(const Text('Jiunge na darasa', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)));
      kids.add(const SizedBox(height: 8));
      kids.add(TextField(
        controller: _code,
        textCapitalization: TextCapitalization.characters,
        decoration: InputDecoration(
          labelText: 'Msimbo wa darasa kutoka kwa mwalimu',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ));
      kids.add(const SizedBox(height: 4));
      kids.add(const Text('Unaweza kujiunga na darasa la shule yako tu. Weka shule kwenye wasifu kwanza.',
          style: TextStyle(fontSize: 12)));
      kids.add(const SizedBox(height: 8));
      kids.add(ElevatedButton(
        onPressed: _busy ? null : _join,
        child: _busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Jiunge'),
      ));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Madarasa')),
      body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: kids)),
    );
  }
}

// ---------------------------------------------------------------- MWALIMU

class ClassTeacherScreen extends StatefulWidget {
  final int id;
  final String name;
  const ClassTeacherScreen({super.key, required this.id, required this.name});
  @override
  State<ClassTeacherScreen> createState() => _TeacherClassState();
}

class _TeacherClassState extends State<ClassTeacherScreen> {
  List<Map<String, dynamic>> _members = [], _posts = [];
  String _code = '', _err = '';
  bool _loading = true, _busy = false;
  final _post = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _post.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final m = await _call('/api/classes.php?a=members&class_id=${widget.id}');
    final v = await _call('/api/classes.php?a=view&class_id=${widget.id}');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (m is Map && m['ok'] == true && v is Map && v['ok'] == true) {
        _members = _lm(m['items']);
        _posts = _lm(v['posts']);
        _code = ((v['class'] as Map)['code'] ?? '').toString();
        _err = '';
      } else {
        _err = _em(m is Map && m['ok'] != true ? m : v, 'Imeshindwa kupakia');
      }
    });
  }

  Future<void> _decide(int uid, bool accept) async {
    final r = await _call('/api/classes.php?a=decide', {'class_id': widget.id, 'user_id': uid, 'accept': accept});
    if (!mounted) return;
    if (r is Map && r['ok'] == true) {
      _load();
    } else {
      _sn(context, _em(r, 'Imeshindwa'));
    }
  }

  Future<void> _menu(String v) async {
    if (v == 'code') {
      if (!await _confirm(context, 'Badilisha msimbo? Msimbo wa zamani hautafanya kazi.')) return;
      final r = await _call('/api/classes.php?a=newcode', {'class_id': widget.id});
      if (!mounted) return;
      if (r is Map && r['ok'] == true) {
        _sn(context, 'Msimbo mpya umetengenezwa');
        _load();
      } else {
        _sn(context, _em(r, 'Imeshindwa'));
      }
    } else if (v == 'close') {
      if (!await _confirm(context, 'Funga darasa hili?')) return;
      final r = await _call('/api/classes.php?a=close', {'class_id': widget.id});
      if (!mounted) return;
      if (r is Map && r['ok'] == true) {
        Navigator.pop(context);
      } else {
        _sn(context, _em(r, 'Imeshindwa'));
      }
    }
  }

  Future<void> _send() async {
    final t = _post.text.trim();
    if (t.isEmpty) return;
    setState(() => _busy = true);
    final r = await _call('/api/classes.php?a=post', {'class_id': widget.id, 'body': t});
    if (!mounted) return;
    setState(() => _busy = false);
    if (r is Map && r['ok'] == true) {
      _post.clear();
      _load();
    } else {
      _sn(context, _em(r, 'Imeshindwa'));
    }
  }

  Widget _studentsTab() {
    final kids = <Widget>[];
    kids.add(Card(
      child: ListTile(
        title: const Text('Msimbo wa darasa'),
        subtitle: Text(_code, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: 3)),
        trailing: IconButton(
          icon: const Icon(Icons.copy_rounded),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: _code));
            _sn(context, 'Msimbo umenakiliwa');
          },
        ),
      ),
    ));
    final pend = _members.where((m) => m['status'] == 'pending').toList();
    final appr = _members.where((m) => m['status'] == 'approved').toList();
    if (pend.isNotEmpty) {
      kids.add(Text('Wanaosubiri idhini (${pend.length})', style: const TextStyle(fontWeight: FontWeight.w700)));
      for (final m in pend) {
        final uid = (m['user_id'] as num).toInt();
        kids.add(Card(
          child: ListTile(
            title: Text('${m['name']}'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              TextButton(onPressed: () => _decide(uid, false), child: const Text('Kataa')),
              ElevatedButton(onPressed: () => _decide(uid, true), child: const Text('Kubali')),
            ]),
          ),
        ));
      }
      kids.add(const SizedBox(height: 12));
    }
    kids.add(Text('Wanafunzi (${appr.length})', style: const TextStyle(fontWeight: FontWeight.w700)));
    if (appr.isEmpty) kids.add(const Padding(padding: EdgeInsets.all(12), child: Text('Bado hakuna mwanafunzi.')));
    for (final m in appr) {
      final uid = (m['user_id'] as num).toInt();
      final today = m['today'] == true;
      kids.add(Card(
        child: ListTile(
          leading: Icon(today ? Icons.check_circle : Icons.radio_button_unchecked, color: today ? Colors.green : Colors.grey),
          title: Text('${m['name']}'),
          subtitle: Text('XP wiki hii: ${m['xp7']} - Streak: ${m['streak']} - XP jumla: ${m['xp']}'),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (await _confirm(context, 'Mwondoe ${m['name']} darasani?')) _decide(uid, false);
            },
            itemBuilder: (_) => const [PopupMenuItem(value: 'rm', child: Text('Ondoa darasani'))],
          ),
        ),
      ));
    }
    return RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: kids));
  }

  Widget _postsTab() {
    return ListView(padding: const EdgeInsets.all(16), children: [
      TextField(
        controller: _post,
        maxLength: 500,
        maxLines: 3,
        decoration: InputDecoration(
          labelText: 'Tangazo kwa wanafunzi wote',
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      ElevatedButton(
        onPressed: _busy ? null : _send,
        child: _busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Tuma tangazo'),
      ),
      const SizedBox(height: 12),
      for (final p in _posts)
        Card(
          child: ListTile(
            title: Text('${p['body']}'),
            subtitle: Text(_day((p['created_at'] as num).toInt())),
          ),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_err.isNotEmpty) {
      body = Center(child: Text(_err));
    } else {
      body = TabBarView(children: [_studentsTab(), _postsTab()]);
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.name),
          actions: [
            PopupMenuButton<String>(
              onSelected: _menu,
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'code', child: Text('Badilisha msimbo')),
                PopupMenuItem(value: 'close', child: Text('Funga darasa')),
              ],
            ),
          ],
          bottom: const TabBar(tabs: [Tab(text: 'Wanafunzi'), Tab(text: 'Matangazo')]),
        ),
        body: body,
      ),
    );
  }
}

// ---------------------------------------------------------------- MWANAFUNZI

class ClassStudentScreen extends StatefulWidget {
  final int id;
  const ClassStudentScreen({super.key, required this.id});
  @override
  State<ClassStudentScreen> createState() => _StudentClassState();
}

class _StudentClassState extends State<ClassStudentScreen> {
  Map<String, dynamic>? _c;
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;
  String _err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await _call('/api/classes.php?a=view&class_id=${widget.id}');
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (r is Map && r['ok'] == true) {
        _c = Map<String, dynamic>.from(r['class'] as Map);
        _posts = _lm(r['posts']);
        _err = '';
      } else {
        _err = _em(r, 'Imeshindwa kupakia');
      }
    });
  }

  Future<void> _leave() async {
    if (!await _confirm(context, 'Ondoka kwenye darasa hili?')) return;
    final r = await _call('/api/classes.php?a=leave', {'class_id': widget.id});
    if (!mounted) return;
    if (r is Map && r['ok'] == true) {
      Navigator.pop(context);
    } else {
      _sn(context, _em(r, 'Imeshindwa'));
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    final c = _c;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (c == null) {
      body = Center(child: Text(_err.isEmpty ? 'Imeshindwa kupakia' : _err));
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.school, color: Colors.blue),
              title: Text('${c['name']}'),
              subtitle: Text('${kTeacherSubjects[c['subject']] ?? c['subject']}\nMwalimu: ${c['teacher']}'),
            ),
          ),
          const SizedBox(height: 8),
          const Text('Matangazo', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          if (_posts.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Hakuna tangazo bado.')),
          for (final p in _posts)
            Card(
              child: ListTile(
                title: Text('${p['body']}'),
                subtitle: Text(_day((p['created_at'] as num).toInt())),
              ),
            ),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: _leave, child: const Text('Ondoka darasani')),
        ]),
      );
    }
    return Scaffold(appBar: AppBar(title: Text(c == null ? 'Darasa' : '${c['name']}')), body: body);
  }
}
