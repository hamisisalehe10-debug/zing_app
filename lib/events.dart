// HaSwa - Events na Offers maalum
import 'package:flutter/material.dart';
import 'api.dart';
import 'debate.dart';
import 'writers.dart';

const String _site = 'https://zingapp.alwaysdata.net';

void _msg(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});
  @override
  State<EventsScreen> createState() => _EventsState();
}

class _EventsState extends State<EventsScreen> {
  Map<String, dynamic> _d = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/events.php?a=info');
      if (mounted) setState(() => _d = Map<String, dynamic>.from(r));
    } catch (_) {}
  }

  void _open(Widget w) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => w)).then((_) => _load());

  @override
  Widget build(BuildContext context) {
    final xmas = DateTime.now().isBefore(DateTime(2027, 1, 7));
    final status = '${_d['status'] ?? ''}';
    return Scaffold(
      appBar: AppBar(title: const Text('Matukio')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (xmas) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network('$_site/assets/xmas/banner.png', errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.record_voice_over_rounded),
              title: const Text('Mdahalo wa Krismasi'),
              subtitle: const Text('Hadi 6 Januari 2027'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _open(const DebateHomeScreen()),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text('Offers maalum', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        Card(
          child: ListTile(
            leading: const Icon(Icons.edit_note_rounded),
            title: const Text('Waandishi wanatafutwa'),
            subtitle: Text('Kitabu: ${_d['book'] ?? 'Human Slavery and Development in Africa'}'
                '${status == 'pending' ? '\nMaombi yako yanakaguliwa' : status == 'accepted' ? '\nUmekubaliwa' : status == 'rejected' ? '\nHayakukubaliwa' : ''}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              if (status.isEmpty) {
                _open(const WriterApplyScreen());
              } else {
                _msg(context, 'Umeshatuma maombi.');
              }
            },
          ),
        ),
        if (status == 'accepted')
          ElevatedButton.icon(
            onPressed: () => _open(const WriterKitchenScreen()),
            icon: const Icon(Icons.menu_book_outlined),
            label: const Text('Jiko la waandishi'),
          ),
        if (_d['admin'] == true)
          OutlinedButton.icon(
            onPressed: () => _open(const ChaptersAdminScreen()),
            icon: const Icon(Icons.rate_review_outlined),
            label: const Text('Sura za waandishi (Admin)'),
          ),
        if (_d['admin'] == true)
          OutlinedButton.icon(
            onPressed: () => _open(const WriterAdminScreen()),
            icon: const Icon(Icons.fact_check_outlined),
            label: const Text('Kagua maombi (Admin)'),
          ),
      ]),
    );
  }
}

class WriterApplyScreen extends StatefulWidget {
  const WriterApplyScreen({super.key});
  @override
  State<WriterApplyScreen> createState() => _ApplyState();
}

class _ApplyState extends State<WriterApplyScreen> {
  final _c = List.generate(6, (_) => TextEditingController());
  String _lang = 'en';
  bool _ok = false, _busy = false;

  @override
  void dispose() {
    for (final x in _c) {
      x.dispose();
    }
    super.dispose();
  }

  Widget _field(int i, String label, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
          controller: _c[i],
          minLines: lines,
          maxLines: lines == 1 ? 1 : 12,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        ),
      );

  Future<void> _send() async {
    setState(() => _busy = true);
    dynamic r;
    try {
      r = await Api.post('/api/events.php?a=apply', {
        'name': _c[0].text,
        'contact': _c[1].text,
        'level': _c[2].text,
        'school': _c[3].text,
        'topic': _c[4].text,
        'sample': _c[5].text,
        'lang': _lang,
        'consent': _ok,
      });
    } catch (_) {}
    if (!mounted) return;
    setState(() => _busy = false);
    if (r is Map && r['ok'] == true) {
      _msg(context, 'Maombi yametumwa.');
      Navigator.pop(context);
    } else {
      _msg(context, r is Map && r['error'] != null ? '${r['error']}' : 'Imeshindwa kutuma.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Omba kuwa mwandishi')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text('Kutuma maombi hakuhakikishi nafasi. Masharti ya uandishi, hakuna malipo, waandishi watatajwa kwa majina kwenye kitabu. Masharti mengine yatakubaliwa kwa maandishi kabla ya kuanza.'),
          const SizedBox(height: 12),
          _field(0, 'Jina kamili'),
          _field(1, 'Simu au barua pepe'),
          _field(2, 'Elimu yako'),
          _field(3, 'Shule au taasisi (hiari)'),
          _field(4, 'Mada au sura unayotaka kuandika'),
          Wrap(spacing: 8, children: [
            ChoiceChip(label: const Text('English'), selected: _lang == 'en', onSelected: (_) => setState(() => _lang = 'en')),
            ChoiceChip(label: const Text('Kiswahili'), selected: _lang == 'sw', onSelected: (_) => setState(() => _lang = 'sw')),
          ]),
          const SizedBox(height: 10),
          _field(5, 'Sampuli ya maandishi yako (maneno 80+)', lines: 6),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _ok,
            onChanged: (v) => setState(() => _ok = v == true),
            title: const Text('Nina miaka 18 au zaidi, au mzazi/mlezi wangu ameridhia'),
          ),
          ElevatedButton(onPressed: _busy ? null : _send, child: const Text('Tuma maombi')),
        ]),
      );
}

class WriterAdminScreen extends StatefulWidget {
  const WriterAdminScreen({super.key});
  @override
  State<WriterAdminScreen> createState() => _AdminState();
}

class _AdminState extends State<WriterAdminScreen> {
  List<dynamic> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.get('/api/events.php?a=list');
      if (mounted && r['items'] is List) setState(() => _items = r['items'] as List);
    } catch (_) {}
  }

  Future<void> _decide(dynamic id, String s) async {
    try {
      await Api.post('/api/events.php?a=decide', {'id': id, 'status': s});
    } catch (_) {}
    _load();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Maombi ya waandishi')),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          if (_items.isEmpty) const Text('Hakuna maombi bado.'),
          for (final x in _items)
            Card(
              child: ExpansionTile(
                title: Text('${x['name']}'),
                subtitle: Text('${x['level']} - ${x['status']}'),
                childrenPadding: const EdgeInsets.all(14),
                children: [
                  SelectableText('${x['contact']}\n${x['school']}\nMada: ${x['topic']}\n\n${x['sample']}'),
                  if (x['status'] == 'accepted')
                    TextButton.icon(
                      onPressed: () => assignChapter(context, x['user_id']),
                      icon: const Icon(Icons.add),
                      label: const Text('Mpe sura'),
                    ),
                  Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                    TextButton(onPressed: () => _decide(x['id'], 'rejected'), child: const Text('Kataa')),
                    ElevatedButton(onPressed: () => _decide(x['id'], 'accepted'), child: const Text('Kubali')),
                  ]),
                ],
              ),
            ),
        ]),
      );
}
