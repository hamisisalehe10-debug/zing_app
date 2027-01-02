// HaSwa - Kesi za Mpelelezi
import 'package:flutter/material.dart';
import 'api.dart';

class CasesScreen extends StatefulWidget {
  const CasesScreen({super.key});
  @override
  State<CasesScreen> createState() => _CasesState();
}

class _CasesState extends State<CasesScreen> {
  List<dynamic>? _items;
  String _err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/cases.php?a=list');
      if (mounted) {
        setState(() {
          _items = r['items'] is List ? r['items'] as List : null;
          _err = r['items'] is List ? '' : '${r['error'] ?? 'Imeshindwa.'}';
        });
      }
    } catch (_) {
      if (mounted) setState(() => _err = 'Hakuna mtandao.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Kesi za Mpelelezi')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          if (_items == null) Text(_err.isEmpty ? 'Inapakia...' : _err),
          for (final c in _items ?? [])
            Card(
              child: ListTile(
                leading: const Icon(Icons.search),
                title: Text('${c['title']}'),
                subtitle: Text('${c['subject']}${c['best'] >= 0 ? ' - Alama bora ${c['best']}' : ''}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context,
                        MaterialPageRoute<void>(builder: (_) => CaseScreen(c: Map<String, dynamic>.from(c as Map))))
                    .then((_) => _load()),
              ),
            ),
        ]),
      );
}

class CaseScreen extends StatefulWidget {
  final Map<String, dynamic> c;
  const CaseScreen({super.key, required this.c});
  @override
  State<CaseScreen> createState() => _CaseState();
}

class _CaseState extends State<CaseScreen> {
  final _ev = TextEditingController(), _ac = TextEditingController();
  int _shown = 1, _choice = -1;
  bool _busy = false;
  Map? _res;
  String _err = '';

  @override
  void dispose() {
    _ev.dispose();
    _ac.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _err = '';
    });
    dynamic r;
    try {
      r = await Api.post('/api/cases.php?a=answer',
          {'id': widget.c['id'], 'choice': _choice, 'evidence': _ev.text, 'action': _ac.text});
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (r is Map && r['ok'] == true) {
        _res = r;
      } else {
        _err = r is Map && r['error'] != null ? '${r['error']}' : 'Hakuna mtandao. Jaribu tena.';
      }
    });
  }

  Widget _box(TextEditingController t, String label) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: TextField(
            controller: t,
            minLines: 3,
            maxLines: 8,
            maxLength: 1500,
            decoration: InputDecoration(labelText: label, border: const OutlineInputBorder())),
      );

  @override
  Widget build(BuildContext context) {
    final clues = widget.c['clues'] as List;
    final options = widget.c['options'] as List;
    final res = _res;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.c['title']}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${widget.c['story']}'),
        const SizedBox(height: 10),
        for (var i = 0; i < _shown; i++)
          Card(child: ListTile(leading: const Icon(Icons.push_pin_outlined), title: Text('${clues[i]}'))),
        if (_shown < clues.length)
          OutlinedButton(onPressed: () => setState(() => _shown++), child: Text('Fungua ushahidi ($_shown/${clues.length})'))
        else ...[
          Text('${widget.c['question']}', style: const TextStyle(fontWeight: FontWeight.w700)),
          for (var i = 0; i < options.length; i++)
            RadioListTile<int>(
              value: i,
              groupValue: _choice,
              title: Text('${options[i]}'),
              onChanged: res == null ? (v) => setState(() => _choice = v ?? -1) : null,
            ),
          _box(_ev, 'Ushahidi gani unaunga mkono? Eleza'),
          _box(_ac, 'Utachukua hatua gani?'),
          if (_err.isNotEmpty) Text(_err, style: const TextStyle(color: Colors.red)),
          if (res == null)
            ElevatedButton(onPressed: _busy ? null : _send, child: Text(_busy ? 'Inasahihisha...' : 'Wasilisha'))
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Alama ${res['score']} / 100', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  Text(res['right'] == true ? 'Uamuzi ni sahihi' : 'Uamuzi si sahihi'),
                  Text('Ushahidi ${res['marks']['evidence']}/4, Hoja ${res['marks']['reasoning']}/4, Hatua ${res['marks']['action']}/4'),
                  const SizedBox(height: 8),
                  Text('${res['feedback']}'),
                  const SizedBox(height: 8),
                  Text('Jibu la mfano: ${res['model']}'),
                ]),
              ),
            ),
        ],
      ]),
    );
  }
}
