// HaSwa - ripoti ya jibu, msimbo wa kualika, mshirika wa kusoma
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';

String _em(dynamic d, String fb) {
  if (d is Map && d['error'] != null) return d['error'].toString();
  return fb;
}

void _sn(BuildContext c, String m) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
}

String _date(int secs) {
  final d = DateTime.fromMillisecondsSinceEpoch(secs * 1000);
  return '${d.day}/${d.month}/${d.year}';
}

int _nowS() => DateTime.now().millisecondsSinceEpoch ~/ 1000;

// ---------------------------------------------------------------- RIPOTI

Future<void> showReportSheet(BuildContext context,
    {required String question, required String answer, String lesson = ''}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ReportSheet(question: question, answer: answer, lesson: lesson),
  );
}

class _ReportSheet extends StatefulWidget {
  final String question, answer, lesson;
  const _ReportSheet({required this.question, required this.answer, required this.lesson});
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  static const _reasons = <String, String>{
    'wrong': 'Jibu si sahihi',
    'unclear': 'Halieleweki',
    'unfit': 'Halifai kwa mwanafunzi',
    'other': 'Sababu nyingine',
  };
  String _reason = '';
  final _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_reason.isEmpty) {
      _sn(context, 'Chagua sababu');
      return;
    }
    setState(() => _busy = true);
    final m = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    dynamic d;
    try {
      d = await Api.post('/api/report.php?a=send', {
        'question': widget.question,
        'answer': widget.answer,
        'lesson': widget.lesson,
        'reason': _reason,
        'note': _note.text.trim(),
      });
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (d is Map && d['ok'] == true) {
      nav.pop();
      m.showSnackBar(const SnackBar(content: Text('Asante, tumepokea ripoti yako')));
    } else {
      m.showSnackBar(SnackBar(content: Text(_em(d, 'Imeshindwa kutuma'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Ripoti jibu hili', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            for (final e in _reasons.entries)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(_reason == e.key ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                    color: _reason == e.key ? Theme.of(context).colorScheme.primary : null),
                title: Text(e.value),
                onTap: () => setState(() => _reason = e.key),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              maxLength: 300,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Maelezo (si lazima)',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : _send,
                child: _busy
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Tuma ripoti'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class ReportsAdminScreen extends StatefulWidget {
  const ReportsAdminScreen({super.key});
  @override
  State<ReportsAdminScreen> createState() => _ReportsAdminState();
}

class _ReportsAdminState extends State<ReportsAdminScreen> {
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
      d = await Api.get('/api/report.php?a=list&status=new');
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (d is Map && d['ok'] == true) {
        _items = (d['items'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _error = '';
      } else {
        _error = _em(d, 'Imeshindwa kupakia');
      }
    });
  }

  Future<void> _resolve(Map<String, dynamic> it, String st) async {
    dynamic d;
    try {
      d = await Api.post('/api/report.php?a=resolve', {'id': it['id'], 'status': st, 'note': ''});
    } catch (_) {
      d = null;
    }
    if (!mounted) return;
    if (d is Map && d['ok'] == true) {
      _load();
    } else {
      _sn(context, _em(d, 'Imeshindwa'));
    }
  }

  static const _rn = {
    'wrong': 'Si sahihi',
    'unclear': 'Halieleweki',
    'unfit': 'Halifai',
    'other': 'Nyingine',
  };

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (_error.isNotEmpty) {
      body = Center(child: Text(_error));
    } else if (_items.isEmpty) {
      body = const Center(child: Text('Hakuna ripoti mpya'));
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(12), children: [
          for (final it in _items)
            Card(
              child: ExpansionTile(
                title: Text(_rn[it['reason']] ?? '${it['reason']}', style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${it['user']} - ${it['lesson']}', maxLines: 1, overflow: TextOverflow.ellipsis),
                childrenPadding: const EdgeInsets.all(14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Swali:', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text('${it['question']}'),
                  const SizedBox(height: 8),
                  const Text('Jibu:', style: TextStyle(fontWeight: FontWeight.w700)),
                  Text('${it['answer']}'),
                  if ('${it['note']}'.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text('Maelezo ya mtumiaji:', style: TextStyle(fontWeight: FontWeight.w700)),
                    Text('${it['note']}'),
                  ],
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => _resolve(it, 'dismissed'), child: const Text('Puuza')),
                    const SizedBox(width: 8),
                    ElevatedButton(onPressed: () => _resolve(it, 'fixed'), child: const Text('Imerekebishwa')),
                  ]),
                ],
              ),
            ),
        ]),
      );
    }
    return Scaffold(appBar: AppBar(title: const Text('Ripoti za majibu')), body: body);
  }
}

// ---------------------------------------------------------------- KUALIKA

class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});
  @override
  State<ReferralScreen> createState() => _RefState();
}

class _RefState extends State<ReferralScreen> {
  Map<String, dynamic>? _d;
  bool _loading = true, _busy = false;
  String _err = '';
  final _in = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    dynamic r;
    try {
      r = await Api.get('/api/referral.php?a=me');
    } catch (_) {
      r = null;
    }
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

  Future<void> _claim() async {
    if (_in.text.trim().isEmpty) {
      _sn(context, 'Andika msimbo');
      return;
    }
    setState(() => _busy = true);
    dynamic r;
    try {
      r = await Api.post('/api/referral.php?a=claim', {'code': _in.text.trim()});
    } catch (_) {
      r = null;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (r is Map && r['ok'] == true) {
      _sn(context, 'Msimbo umekubaliwa. Maliza somo moja kupata zawadi.');
      _in.clear();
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
      final code = (d['code'] ?? '').toString();
      final days = (d['days'] as num?)?.toInt() ?? 3;
      final pu = (d['premium_until'] as num?)?.toInt() ?? 0;
      final claimed = d['claimed'];
      kids.add(Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Msimbo wako wa kualika', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: Text(code, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 3)),
              ),
              IconButton(
                icon: const Icon(Icons.copy_rounded),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                  _sn(context, 'Msimbo umenakiliwa');
                },
              ),
            ]),
            const SizedBox(height: 8),
            Text('Rafiki akitumia msimbo wako na kumaliza somo la kwanza, nyote wawili mnapata siku $days za premium.'),
          ]),
        ),
      ));
      kids.add(Card(
        child: ListTile(
          leading: const Icon(Icons.group),
          title: Text('Walioalikwa: ${d['invited'] ?? 0}'),
          subtitle: Text('Waliokamilisha na kupata zawadi: ${d['rewarded'] ?? 0}'),
        ),
      ));
      if (pu > _nowS()) {
        kids.add(Card(
          child: ListTile(
            leading: const Icon(Icons.workspace_premium, color: Colors.amber),
            title: Text('Premium hadi ${_date(pu)}'),
          ),
        ));
      }
      kids.add(const SizedBox(height: 8));
      if (claimed == null) {
        kids.add(const Text('Una msimbo wa rafiki?', style: TextStyle(fontWeight: FontWeight.w700)));
        kids.add(const SizedBox(height: 8));
        kids.add(TextField(
          controller: _in,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(
            labelText: 'Msimbo wa rafiki',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ));
        kids.add(const SizedBox(height: 8));
        kids.add(ElevatedButton(
          onPressed: _busy ? null : _claim,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Tumia msimbo'),
        ));
      } else {
        kids.add(Text(claimed == 'rewarded'
            ? 'Umepata zawadi ya msimbo wa kualika.'
            : 'Umetumia msimbo wa rafiki. Maliza somo moja kupata zawadi.'));
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Alika marafiki')),
      body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: kids)),
    );
  }
}

// ---------------------------------------------------------------- MSHIRIKA

class PartnerScreen extends StatefulWidget {
  const PartnerScreen({super.key});
  @override
  State<PartnerScreen> createState() => _PartnerState();
}

class _PartnerState extends State<PartnerScreen> {
  Map<String, dynamic>? _d;
  bool _loading = true, _busy = false;
  String _err = '';
  final _in = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    dynamic r;
    try {
      r = await Api.get('/api/partner.php?a=me');
    } catch (_) {
      r = null;
    }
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

  Future<void> _act(String a, Map<String, dynamic> body, String okMsg) async {
    if (_busy) return;
    setState(() => _busy = true);
    dynamic r;
    try {
      r = await Api.post('/api/partner.php?a=$a', body);
    } catch (_) {
      r = null;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (r is Map && r['ok'] == true) {
      _sn(context, okMsg);
      _in.clear();
      _load();
    } else {
      _sn(context, _em(r, 'Imeshindwa'));
    }
  }

  Future<void> _end(int id) async {
    final go = await showDialog<bool>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: const Text('Maliza ushirikiano?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx, false), child: const Text('Hapana')),
          ElevatedButton(onPressed: () => Navigator.pop(dctx, true), child: const Text('Ndiyo')),
        ],
      ),
    );
    if (go == true) _act('end', {'id': id}, 'Ushirikiano umeisha');
  }

  Widget _line(String name, dynamic streak, bool today) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
        const Icon(Icons.local_fire_department, color: Colors.orange),
        Text(' ${streak ?? 0}'),
        const SizedBox(width: 14),
        Icon(today ? Icons.check_circle : Icons.radio_button_unchecked, color: today ? Colors.green : Colors.grey),
        Text(today ? ' leo' : ' bado'),
      ]),
    );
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
      final act = d['active'] is Map ? Map<String, dynamic>.from(d['active'] as Map) : null;
      final List inc = d['incoming'] is List ? d['incoming'] as List : <dynamic>[];
      final List outg = d['outgoing'] is List ? d['outgoing'] as List : <dynamic>[];
      final code = (d['my_code'] ?? '').toString();
      if (act != null) {
        kids.add(Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Mshirika wako wa kusoma', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _line((act['name'] ?? '').toString(), act['streak'], act['studied_today'] == true),
              const Divider(),
              _line('Wewe', act['my_streak'], act['my_studied_today'] == true),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => _end((act['id'] as num).toInt()),
                  child: const Text('Maliza ushirikiano'),
                ),
              ),
            ]),
          ),
        ));
      } else {
        kids.add(Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tafuta mshirika wa kusoma', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text('Someni pamoja na muhamasishane kila siku. Mpeane misimbo kisha mmoja amtumie mwenzake ombi.'),
              const SizedBox(height: 12),
              Row(children: [
                const Text('Msimbo wako: '),
                Text(code, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2)),
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: code));
                    _sn(context, 'Msimbo umenakiliwa');
                  },
                ),
              ]),
              const SizedBox(height: 8),
              TextField(
                controller: _in,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Msimbo wa rafiki',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _busy
                    ? null
                    : () {
                        if (_in.text.trim().isEmpty) {
                          _sn(context, 'Andika msimbo');
                          return;
                        }
                        _act('invite', {'code': _in.text.trim()}, 'Ombi limetumwa');
                      },
                child: const Text('Tuma ombi'),
              ),
            ]),
          ),
        ));
      }
      if (inc.isNotEmpty) {
        kids.add(const SizedBox(height: 12));
        kids.add(const Text('Maombi uliyopokea', style: TextStyle(fontWeight: FontWeight.w700)));
        for (final e in inc) {
          final m = Map<String, dynamic>.from(e as Map);
          final id = (m['id'] as num).toInt();
          kids.add(Card(
            child: ListTile(
              title: Text((m['name'] ?? '').toString()),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                TextButton(
                    onPressed: _busy ? null : () => _act('respond', {'id': id, 'accept': false}, 'Umekataa'),
                    child: const Text('Kataa')),
                ElevatedButton(
                    onPressed: _busy ? null : () => _act('respond', {'id': id, 'accept': true}, 'Mmekuwa washirika'),
                    child: const Text('Kubali')),
              ]),
            ),
          ));
        }
      }
      if (outg.isNotEmpty) {
        kids.add(const SizedBox(height: 12));
        kids.add(const Text('Maombi uliyotuma', style: TextStyle(fontWeight: FontWeight.w700)));
        for (final e in outg) {
          final m = Map<String, dynamic>.from(e as Map);
          final id = (m['id'] as num).toInt();
          kids.add(Card(
            child: ListTile(
              title: Text((m['name'] ?? '').toString()),
              subtitle: const Text('Inasubiri jibu'),
              trailing: TextButton(
                  onPressed: _busy ? null : () => _act('end', {'id': id}, 'Ombi limefutwa'), child: const Text('Futa')),
            ),
          ));
        }
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mshirika wa kusoma')),
      body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: kids)),
    );
  }
}
