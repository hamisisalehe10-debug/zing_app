// HaSwa - Jiko la waandishi
import 'package:flutter/material.dart';
import 'api.dart';

const _status = {'assigned': 'Unaandika', 'submitted': 'Inakaguliwa', 'revise': 'Rekebisha', 'approved': 'Imeidhinishwa'};

Future<bool> _post(BuildContext c, String a, Map<String, dynamic> body) async {
  dynamic r;
  try {
    r = await Api.post('/api/events.php?a=$a', body);
  } catch (_) {}
  final ok = r is Map && r['ok'] == true;
  if (c.mounted) {
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(
        content: Text(ok ? 'Imehifadhiwa.' : (r is Map && r['error'] != null ? '${r['error']}' : 'Haikuhifadhiwa. Angalia mtandao.'))));
  }
  return ok;
}

Future<void> assignChapter(BuildContext context, dynamic userId) async {
  final t = TextEditingController(), i = TextEditingController();
  final go = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Mpe sura'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: t, decoration: const InputDecoration(labelText: 'Kichwa cha sura')),
          TextField(controller: i, minLines: 3, maxLines: 6, decoration: const InputDecoration(labelText: 'Maelekezo')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Ghairi')),
        ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Tuma')),
      ],
    ),
  );
  if (go == true && context.mounted) {
    await _post(context, 'assign', {'user_id': userId, 'title': t.text, 'instructions': i.text});
  }
}

class WriterKitchenScreen extends StatefulWidget {
  const WriterKitchenScreen({super.key});
  @override
  State<WriterKitchenScreen> createState() => _KitchenState();
}

class _KitchenState extends State<WriterKitchenScreen> {
  List<dynamic>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/events.php?a=mine');
      if (mounted && r['items'] is List) setState(() => _items = r['items'] as List);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Jiko la waandishi')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          if (_items == null) const Text('Inapakia...'),
          if (_items != null && _items!.isEmpty) const Text('Bado hujapewa sura.'),
          for (final x in _items ?? [])
            Card(
              child: ListTile(
                title: Text('${x['title']}'),
                subtitle: Text(_status['${x['status']}'] ?? '${x['status']}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                        context, MaterialPageRoute<void>(builder: (_) => ChapterScreen(c: Map<String, dynamic>.from(x as Map))))
                    .then((_) => _load()),
              ),
            ),
        ]),
      );
}

class ChapterScreen extends StatefulWidget {
  final Map<String, dynamic> c;
  const ChapterScreen({super.key, required this.c});
  @override
  State<ChapterScreen> createState() => _ChapterState();
}

class _ChapterState extends State<ChapterScreen> {
  late final _draft = TextEditingController(text: '${widget.c['draft'] ?? ''}');
  String _saved = '';

  @override
  void initState() {
    super.initState();
    _saved = _draft.text;
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _save(bool submit) async {
    final text = _draft.text;
    if (await _post(context, 'save', {'id': widget.c['id'], 'draft': text, 'submit': submit})) {
      _saved = text;
      if (submit && mounted) Navigator.pop(context);
    }
  }

  Future<bool> _leave() async {
    if (_draft.text == _saved) return true;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hujahifadhi. Utoke?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Baki')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Toka')),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final s = '${widget.c['status']}';
    final edit = s == 'assigned' || s == 'revise';
    return WillPopScope(
      onWillPop: _leave,
      child: Scaffold(
        appBar: AppBar(title: Text('${widget.c['title']}')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Text('${widget.c['instructions']}'),
          if ('${widget.c['comment']}'.isNotEmpty)
            Card(child: Padding(padding: const EdgeInsets.all(12), child: Text('Maoni ya mhariri: ${widget.c['comment']}'))),
          const SizedBox(height: 12),
          TextField(
            controller: _draft,
            readOnly: !edit,
            minLines: 12,
            maxLines: null,
            maxLength: 30000,
            decoration: const InputDecoration(labelText: 'Rasimu', border: OutlineInputBorder()),
          ),
          if (edit) ...[
            OutlinedButton(onPressed: () => _save(false), child: const Text('Hifadhi')),
            ElevatedButton(onPressed: () => _save(true), child: const Text('Wasilisha')),
          ],
        ]),
      ),
    );
  }
}

class ChaptersAdminScreen extends StatefulWidget {
  const ChaptersAdminScreen({super.key});
  @override
  State<ChaptersAdminScreen> createState() => _ChaptersAdminState();
}

class _ChaptersAdminState extends State<ChaptersAdminScreen> {
  List<dynamic> _items = [];
  final Map<dynamic, TextEditingController> _notes = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _notes.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/events.php?a=chapters');
      if (mounted && r['items'] is List) setState(() => _items = r['items'] as List);
    } catch (_) {}
  }

  Future<void> _review(dynamic id, String s) async {
    await _post(context, 'review', {'id': id, 'status': s, 'comment': _notes[id]?.text ?? ''});
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Sura za waandishi')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          if (_items.isEmpty) const Text('Hakuna sura bado.'),
          for (final x in _items)
            Card(
              child: ExpansionTile(
                title: Text('${x['title']}'),
                subtitle: Text('${x['name']} - ${_status['${x['status']}'] ?? x['status']}'),
                childrenPadding: const EdgeInsets.all(14),
                children: [
                  SelectableText('${x['draft']}'),
                  if (x['status'] == 'submitted') ...[
                    TextField(
                      controller: _notes.putIfAbsent(x['id'], () => TextEditingController()),
                      maxLines: null,
                      decoration: const InputDecoration(labelText: 'Maoni'),
                    ),
                    Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                      TextButton(onPressed: () => _review(x['id'], 'revise'), child: const Text('Arekebishe')),
                      ElevatedButton(onPressed: () => _review(x['id'], 'approved'), child: const Text('Idhinisha')),
                    ]),
                  ],
                ],
              ),
            ),
        ]),
      );
}
