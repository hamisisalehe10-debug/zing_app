import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'api.dart';

const _api = '/api/stories.php';
List<Map<String, dynamic>> _maps(dynamic x) =>
    (x as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

Future<File?> _fetch(dynamic name) async {
  if (name == null || '$name'.isEmpty) return null;
  final f = File('${(await getTemporaryDirectory()).path}/story_$name');
  if (await f.exists()) return f;
  try {
    final r = await http
        .get(Uri.parse('$baseUrl$_api?a=file&n=$name'), headers: Api.imgHeaders)
        .timeout(const Duration(seconds: 40));
    if (r.statusCode != 200) return null;
    return f.writeAsBytes(r.bodyBytes);
  } catch (_) {
    return null;
  }
}

Widget _picture(dynamic name) => FutureBuilder<File?>(
    key: ValueKey('$name'),
    future: _fetch(name),
    builder: (c, s) => Container(
        height: 220,
        color: const Color(0xFFFFF6E5),
        alignment: Alignment.center,
        child: s.data == null ? const Icon(Icons.image_outlined) : Image.file(s.data!)));

Future<List<String>?> _ask(BuildContext c, List<String> labels, List<String> values) {
  final ctl = [for (final v in values) TextEditingController(text: v)];
  return showDialog<List<String>>(
      context: c,
      builder: (c) => AlertDialog(
            content: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (var i = 0; i < ctl.length; i++)
                TextField(controller: ctl[i], maxLines: null,
                    decoration: InputDecoration(labelText: labels[i])),
            ])),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: const Text('Ghairi')),
              TextButton(
                  onPressed: () => Navigator.pop(c, [for (final t in ctl) t.text]),
                  child: const Text('Hifadhi')),
            ],
          ));
}

class StoryStudio extends StatefulWidget {
  const StoryStudio({super.key});
  @override
  State<StoryStudio> createState() => _StudioState();
}

class _StudioState extends State<StoryStudio> {
  List<Map<String, dynamic>> items = [];
  bool busy = true;
  final player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  void _say(dynamic m) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$m')));
  }

  Future<void> _load() async {
    final d = await Api.get('$_api?a=list');
    if (!mounted) return;
    if (d['error'] != null) _say(d['error']);
    setState(() {
      busy = false;
      items = _maps(d['items']);
    });
  }

  Future<void> _send(Map<String, dynamic> body) async {
    setState(() => busy = true);
    final d = await Api.post(_api, body);
    if (d['error'] != null) _say(d['error']);
    await _load();
  }

  Future<void> _upload(int id, int page, String kind, String path) async =>
      _send({'a': 'upload', 'id': id, 'page': page, 'kind': kind,
        'ext': path.split('.').last, 'data': base64Encode(await File(path).readAsBytes())});

  Future<void> _record(int id, int page, String kind) async {
    await player.stop();
    if (!mounted) return;
    final path = await showModalBottomSheet<String>(
        context: context, isDismissible: false, enableDrag: false,
        builder: (_) => const _Recorder());
    if (path != null) await _upload(id, page, kind, path);
  }

  Widget _track(String label, dynamic name, int id, int page, String kind) =>
      Row(children: [
        Expanded(child: Text('$label ${'$name'.isEmpty ? '(hakuna)' : '(ipo)'}')),
        IconButton(icon: const Icon(Icons.mic), onPressed: () => _record(id, page, kind)),
        if ('$name'.isNotEmpty) ...[
          IconButton(
              icon: const Icon(Icons.play_arrow),
              onPressed: () async {
                final f = await _fetch(name);
                if (f != null) await player.play(DeviceFileSource(f.path));
              }),
          IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _send({'a': 'clear', 'id': id, 'page': page, 'kind': kind})),
        ],
      ]);

  Future<void> _edit(Map<String, dynamic>? s) async {
    final v = await _ask(context,
        ['Kichwa', 'Maswali: swali | jibu sahihi | kosa | kosa (mstari mmoja kila swali)'],
        ['${s?['title'] ?? ''}', '${s?['questions'] ?? ''}']);
    if (v != null) {
      await _send({'a': 'save', 'id': s?['id'] ?? 0, 'title': v[0], 'questions': v[1]});
    }
  }

  Future<void> _text(int id, int page, String old) async {
    final v = await _ask(context, ['Maandishi ya ukurasa $page'], [old]);
    if (v != null) await _send({'a': 'text', 'id': id, 'page': page, 'body': v[0]});
  }

  Future<void> _delete(int id) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(title: const Text('Futa hadithi yote?'), actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Hapana')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Futa')),
            ]));
    if (yes == true) await _send({'a': 'delete', 'id': id});
  }

  Widget _story(Map<String, dynamic> s) {
    final id = int.parse('${s['id']}');
    final pages = _maps(s['pages']);
    final on = '${s['published']}' == '1';
    return ExpansionTile(
        key: PageStorageKey(id),
        title: Text('${s['title']}'),
        subtitle: Text(on ? 'Imechapishwa' : 'Rasimu'),
        childrenPadding: const EdgeInsets.all(12),
        children: [
          Wrap(spacing: 8, children: [
            FilledButton(
                onPressed: () => _send({'a': 'publish', 'id': id, 'on': !on}),
                child: Text(on ? 'Ficha' : 'Chapisha')),
            OutlinedButton(onPressed: () => _edit(s), child: const Text('Hariri')),
            OutlinedButton(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute<void>(builder: (_) => StoryReader(story: s))),
                child: const Text('Hakiki')),
            TextButton(onPressed: () => _delete(id), child: const Text('Futa')),
          ]),
          _track('Muziki wa chini', s['music'], id, 0, 'music'),
          for (final p in pages) ...[
            const Divider(),
            _picture(p['image']),
            ListTile(
                title: Text('${p['page']}. ${p['body']}'),
                trailing: const Icon(Icons.edit),
                onTap: () => _text(id, int.parse('${p['page']}'), '${p['body']}')),
            TextButton.icon(
                icon: const Icon(Icons.image_outlined),
                label: const Text('Weka picha'),
                onPressed: () async {
                  final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200, imageQuality: 80);
                  if (x != null) await _upload(id, int.parse('${p['page']}'), 'image', x.path);
                }),
            TextButton.icon(
                icon: const Icon(Icons.animation),
                label: const Text('Weka katuni'),
                onPressed: () async {
                  final x = await ImagePicker().pickImage(source: ImageSource.gallery);
                  if (x != null) await _upload(id, int.parse('${p['page']}'), 'image', x.path);
                }),
            _track('Sauti', p['audio'], id, int.parse('${p['page']}'), 'audio'),
            _track('Athari', p['sfx'], id, int.parse('${p['page']}'), 'sfx'),
          ],
          TextButton(
              onPressed: () => _text(id, pages.isEmpty ? 1 : int.parse('${pages.last['page']}') + 1, ''),
              child: const Text('Ongeza ukurasa')),
        ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Studio ya Hadithi')),
      floatingActionButton: FloatingActionButton(
          onPressed: () => _edit(null), child: const Icon(Icons.add)),
      body: Column(children: [
        if (busy) const LinearProgressIndicator(),
        Expanded(child: ListView(children: [for (final s in items) _story(s)])),
      ]));
}

class _Recorder extends StatefulWidget {
  const _Recorder();
  @override
  State<_Recorder> createState() => _RecorderState();
}

class _RecorderState extends State<_Recorder> {
  final rec = AudioRecorder();
  final player = AudioPlayer();
  Timer? timer;
  String state = 'idle';
  String? path;
  int secs = 0;

  @override
  void dispose() {
    timer?.cancel();
    rec.dispose();
    player.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (!await rec.hasPermission()) return;
    await player.stop();
    final p = '${(await getTemporaryDirectory()).path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await rec.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 48000, numChannels: 1,
            autoGain: true, noiseSuppress: true),
        path: p);
    secs = 0;
    timer?.cancel();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && state == 'on') setState(() => secs++);
    });
    if (mounted) setState(() => state = 'on');
  }

  Widget _b(IconData i, String t, VoidCallback f) =>
      TextButton.icon(onPressed: f, icon: Icon(i), label: Text(t));

  @override
  Widget build(BuildContext context) => SafeArea(
      child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${secs}s', style: const TextStyle(fontSize: 32)),
            Wrap(alignment: WrapAlignment.center, children: [
              if (state == 'idle') _b(Icons.mic, 'Anza', _start),
              if (state == 'on')
                _b(Icons.pause, 'Simamisha', () async {
                  await rec.pause();
                  setState(() => state = 'paused');
                }),
              if (state == 'paused')
                _b(Icons.mic, 'Endelea', () async {
                  await rec.resume();
                  setState(() => state = 'on');
                }),
              if (state == 'on' || state == 'paused')
                _b(Icons.stop, 'Maliza', () async {
                  path = await rec.stop();
                  timer?.cancel();
                  if (mounted) setState(() => state = 'done');
                }),
              if (state == 'done') ...[
                _b(Icons.play_arrow, 'Sikiliza', () {
                  if (path != null) player.play(DeviceFileSource(path!));
                }),
                _b(Icons.refresh, 'Rudia', _start),
                _b(Icons.check, 'Hifadhi', () => Navigator.pop(context, path)),
              ],
              _b(Icons.close, 'Funga', () => Navigator.pop(context)),
            ]),
          ])));
}

class StoryReader extends StatefulWidget {
  const StoryReader({super.key, required this.story});
  final Map<String, dynamic> story;
  @override
  State<StoryReader> createState() => _ReaderState();
}

class _ReaderState extends State<StoryReader> {
  late final pages = _maps(widget.story['pages']);
  late final quiz = '${widget.story['questions']}'
      .split('\n')
      .map((l) => l.split('|').map((e) => e.trim()).toList())
      .where((p) => p.length > 2)
      .map((p) => (q: p[0], right: p[1], options: p.sublist(1)..shuffle()))
      .toList();
  final voice = AudioPlayer(), music = AudioPlayer();
  final Map<int, String> picked = {};
  int i = 0, turn = 0;
  StreamSubscription<void>? sub;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final mix = AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build();
    await voice.setAudioContext(mix);
    await music.setAudioContext(mix);
    _play();
    final m = await _fetch(widget.story['music']);
    if (m != null && mounted) {
      await music.setReleaseMode(ReleaseMode.loop);
      await music.play(DeviceFileSource(m.path), volume: 0.15);
    }
  }

  Future<void> _play() async {
    final mine = ++turn;
    await sub?.cancel();
    await voice.stop();
    if (i >= pages.length) return;
    final a = await _fetch(pages[i]['audio']);
    final fx = await _fetch(pages[i]['sfx']);
    if (!mounted || mine != turn) return;
    if (a == null) return;
    sub = voice.onPlayerComplete.listen((_) {
      sub?.cancel();
      if (fx != null && mine == turn) voice.play(DeviceFileSource(fx.path));
    });
    await voice.play(DeviceFileSource(a.path));
  }

  void _go(int n) {
    setState(() => i = n);
    _play();
  }

  @override
  void dispose() {
    turn++;
    sub?.cancel();
    voice.dispose();
    music.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text('${widget.story['title']}')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (i < pages.length) ...[
          _picture(pages[i]['image']),
          const SizedBox(height: 16),
          Text('${pages[i]['body']}', style: const TextStyle(fontSize: 20)),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            IconButton(icon: const Icon(Icons.arrow_back), onPressed: i > 0 ? () => _go(i - 1) : null),
            IconButton(icon: const Icon(Icons.replay), onPressed: _play),
            IconButton(icon: const Icon(Icons.arrow_forward), onPressed: () => _go(i + 1)),
          ]),
        ] else ...[
          for (var n = 0; n < quiz.length; n++) ...[
            Text(quiz[n].q, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            for (final o in quiz[n].options)
              ListTile(
                  title: Text(o),
                  trailing: picked[n] == o
                      ? Icon(o == quiz[n].right ? Icons.check_circle : Icons.cancel,
                          color: o == quiz[n].right ? Colors.green : Colors.red)
                      : null,
                  onTap: () => setState(() => picked[n] = o)),
          ],
          TextButton(onPressed: () => _go(0), child: const Text('Soma tena')),
        ],
      ]));
}

class StoryList extends StatefulWidget {
  const StoryList({super.key});
  @override
  State<StoryList> createState() => _StoryListState();
}

class _StoryListState extends State<StoryList> {
  List<Map<String, dynamic>> items = [];
  bool busy = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('$_api?a=list');
    if (!mounted) return;
    setState(() {
      busy = false;
      error = d['error']?.toString();
      items = _maps(d['items']).where((s) => '${s['published']}' == '1').toList();
    });
  }

  Widget _card(Map<String, dynamic> s) {
    final pages = _maps(s['pages']);
    return Card(
        clipBehavior: Clip.antiAlias,
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
            onTap: () => Navigator.push(context,
                MaterialPageRoute<void>(builder: (_) => StoryReader(story: s))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _picture(pages.isEmpty ? null : pages.first['image']),
              ListTile(
                  title: Text('${s['title']}'),
                  trailing: const Icon(Icons.play_circle_fill)),
            ])));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Hadithi')),
      body: busy
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(12), children: [
                if (error != null) Text(error!),
                if (error == null && items.isEmpty)
                  const Text('Hadithi zinakuja hivi karibuni.'),
                for (final s in items) _card(s),
              ])));
}
