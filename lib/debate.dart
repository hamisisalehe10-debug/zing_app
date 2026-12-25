// HaSwa - Mdahalo (Debate) wa English na Kiswahili
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'myvoice.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';
import 'api.dart';
import 'coach.dart';

String _em(dynamic d, String fb) {
  if (d is Map && d['error'] != null) return d['error'].toString();
  return fb;
}

void _sn(BuildContext c, String m) {
  ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
}

Future<dynamic> _call(String path, [Map<String, dynamic>? body]) async {
  try {
    return body == null ? await Api.get(path) : await Api.post(path, body);
  } catch (_) {
    return null;
  }
}

List<Map<String, dynamic>> _lm(dynamic v) {
  if (v is! List) return <Map<String, dynamic>>[];
  return v.map((e) => Map<String, dynamic>.from(e as Map)).toList();
}

const String _site = 'https://zingapp.alwaysdata.net';
int _nowS() => DateTime.now().millisecondsSinceEpoch ~/ 1000;
String _sideName(String s) => s == 'prop' ? 'Kukubali (Proposition)' : 'Kupinga (Opposition)';
String _langName(String l) => l == 'sw' ? 'Kiswahili' : 'English';
String _mmss(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

String _leftText(int secs) {
  if (secs <= 0) return 'muda umeisha';
  final h = secs ~/ 3600;
  final m = (secs % 3600) ~/ 60;
  return h > 0 ? 'saa $h dakika $m' : 'dakika $m';
}

Future<void> _openCert(String code) async {
  await launchUrl(Uri.parse('$_site/cert.php?c=$code'), mode: LaunchMode.externalApplication);
}

Future<bool> _setVoice(FlutterTts t, bool sw) async {
  for (final code in sw ? ['sw-TZ', 'sw-KE', 'sw'] : ['en-US', 'en-GB']) {
    try {
      final ok = await t.isLanguageAvailable(code);
      if (ok == true || ok == 1) {
        await t.setLanguage(code);
        await t.setSpeechRate(0.45);
        return true;
      }
    } catch (_) {}
  }
  return false;
}

// Sauti ya HaSwa (ndani ya simu) - haihitaji Settings za simu
class _HaSwaVoice {
  final AudioPlayer _p = AudioPlayer();
  Completer<void>? _wait;
  int _run = 0;

  static List<String> _parts(String t) {
    final out = <String>[];
    var cur = '';
    for (final w in t.split(RegExp(r'\s+'))) {
      cur = cur.isEmpty ? w : '$cur $w';
      if (cur.length > 180 || (cur.length > 60 && RegExp(r'[.!?]$').hasMatch(w))) {
        out.add(cur);
        cur = '';
      }
    }
    if (cur.isNotEmpty) out.add(cur);
    return out;
  }

  /// false = sauti bado haijapakuliwa
  Future<bool> play(String text, String lang) async {
    final run = ++_run;
    for (final part in _parts(text)) {
      final bytes = await MyVoice.synth(part, lang);
      if (run != _run) return true;
      if (bytes == null) return false;
      final c = _wait = Completer<void>();
      final sub = _p.onPlayerComplete.listen((_) {
        if (!c.isCompleted) c.complete();
      });
      try {
        await _p.play(BytesSource(bytes));
        await c.future.timeout(const Duration(seconds: 40));
      } catch (_) {
      } finally {
        await sub.cancel();
      }
      if (run != _run) return true;
    }
    return true;
  }

  Future<void> stop() async {
    _run++;
    final c = _wait;
    if (c != null && !c.isCompleted) c.complete();
    try {
      await _p.stop();
    } catch (_) {}
  }
}

Future<void> _downloadVoice(BuildContext context) async {
  final old = MyVoice.askData;
  MyVoice.askData = (int bytes) async {
    if (!context.mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Pakua sauti ya HaSwa?'),
        content: Text('Takriban MB ${(bytes / 1048576).ceil()} za data. Ni mara moja tu.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Baadaye')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Pakua')),
        ],
      ),
    );
    return ok == true;
  };
  try {
    await MyVoice.start();
  } catch (_) {}
  MyVoice.askData = old;
}

// ---------------------------------------------------------------- NYUMBANI

class DebateHomeScreen extends StatefulWidget {
  const DebateHomeScreen({super.key});
  @override
  State<DebateHomeScreen> createState() => _HomeState();
}

class _HomeState extends State<DebateHomeScreen> {
  Map<String, dynamic>? _d;
  bool _loading = true;
  String _err = '';
  String _lang = 'en';
  String _cat = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await _call('/api/debate.php?a=list');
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

  String _status(Map<String, dynamic> it) {
    final st = '${it['status']}';
    final out = it['outcome'];
    if (st == 'active') return it['my_turn'] == true ? 'Zamu yako' : 'Anasubiri ${it['opponent']}';
    if (st == 'judging') return 'Jaji anahesabu alama';
    if (out == 'won') return 'Umeshinda';
    if (out == 'lost') return 'Umeshindwa';
    if (out == 'draw') return 'Sare';
    return 'Imeisha';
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
      kids.add(Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.record_voice_over_rounded, size: 30, color: Colors.blue),
              const SizedBox(width: 12),
              const Expanded(child: Text('Mdahalo (Debate)', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 8),
            const Text('Shindana kwa hotuba fupi zenye muda, jaji wa AI akupe alama, na ushinde cheti cha ubora wa kuzungumza.'),
            const SizedBox(height: 6),
            Text('Vyeti vyako: ${d['certificates'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
        ),
      ));
      kids.add(const SizedBox(height: 8));
      kids.add(const Text('Lugha ya mdahalo', style: TextStyle(fontWeight: FontWeight.w700)));
      kids.add(Wrap(spacing: 8, children: [
        ChoiceChip(label: const Text('English'), selected: _lang == 'en', onSelected: (_) => setState(() => _lang = 'en')),
        ChoiceChip(label: const Text('Kiswahili'), selected: _lang == 'sw', onSelected: (_) => setState(() => _lang = 'sw')),
      ]));
      final xmas = d['xmas'] == true;
      if (xmas) {
        kids.add(const SizedBox(height: 10));
        kids.add(GestureDetector(
          onTap: () => setState(() => _cat = 'xmas'),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.network('$_site/assets/xmas/banner.png', errorBuilder: (_, __, ___) => const SizedBox.shrink()),
          ),
        ));
      }
      kids.add(const SizedBox(height: 10));
      kids.add(const Text('Aina ya mada', style: TextStyle(fontWeight: FontWeight.w700)));
      kids.add(Wrap(spacing: 8, children: [
        for (final c in [
          ['', 'Zote'],
          ['easy', 'Rahisi'],
          ['medium', 'Kati'],
          ['hard', 'Ngumu'],
          if (xmas) ['xmas', 'Krismasi'],
        ])
          ChoiceChip(label: Text(c[1]), selected: _cat == c[0], onSelected: (_) => setState(() => _cat = c[0])),
      ]));
      kids.add(const SizedBox(height: 10));
      kids.add(ElevatedButton.icon(
        onPressed: () => _open(DebateMatchScreen(lang: _lang, ai: false, cat: _cat)),
        icon: const Icon(Icons.search),
        label: const Text('Tafuta mpinzani'),
      ));
      kids.add(OutlinedButton.icon(
        onPressed: () => _open(DebateMatchScreen(lang: _lang, ai: true, cat: _cat)),
        icon: const Icon(Icons.smart_toy_outlined),
        label: const Text('Fanya mazoezi na AI'),
      ));
      kids.add(const SizedBox(height: 6));
      kids.add(const Text(
          'Cheti kinatolewa ukimshinda mwanafunzi au HaSwa AI kwa alama 70+ na hotuba za sauti zilizo ndani ya muda (kimoja kwa siku 7).',
          style: TextStyle(fontSize: 12)));
      kids.add(const SizedBox(height: 16));
      kids.add(const Text('Midahalo yangu', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)));
      final items = _lm(d['items']);
      if (items.isEmpty) kids.add(const Padding(padding: EdgeInsets.all(12), child: Text('Bado hujashiriki mdahalo.')));
      for (final it in items) {
        final mine = it['my_turn'] == true;
        kids.add(Card(
          child: ListTile(
            title: Text('${it['motion']}', maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text('${_langName('${it['lang']}')} - ${it['opponent']}\n${_status(it)}',
                style: TextStyle(color: mine ? Colors.orange : null, fontWeight: mine ? FontWeight.w700 : null)),
            isThreeLine: true,
            trailing: it['cert'] != null
                ? const Icon(Icons.workspace_premium, color: Colors.amber)
                : const Icon(Icons.chevron_right),
            onTap: () => _open(DebateRoomScreen(id: (it['id'] as num).toInt())),
          ),
        ));
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mdahalo')),
      body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: kids)),
    );
  }
}

// ---------------------------------------------------------------- KUTAFUTA MPINZANI

class DebateMatchScreen extends StatefulWidget {
  final String lang;
  final bool ai;
  final String cat;
  const DebateMatchScreen({super.key, required this.lang, required this.ai, this.cat = ''});
  @override
  State<DebateMatchScreen> createState() => _MatchState();
}

class _MatchState extends State<DebateMatchScreen> {
  Timer? _t;
  int _waited = 0;
  String _msg = 'Inatafuta mpinzani...';
  String _err = '';
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _t?.cancel();
    if (!_done && !widget.ai) _call('/api/debate.php?a=queue_leave', <String, dynamic>{});
    super.dispose();
  }

  void _room(int id) {
    _done = true;
    _t?.cancel();
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => DebateRoomScreen(id: id)));
  }

  Future<void> _aiMatch() async {
    _t?.cancel();
    setState(() => _msg = 'HaSwa AI inajiandaa kuwa mpinzani wako...');
    final r = await _call('/api/debate.php?a=ai_match', {'lang': widget.lang, 'cat': widget.cat});
    if (!mounted) return;
    if (r is Map && r['ok'] == true) {
      _room((r['debate_id'] as num).toInt());
    } else {
      setState(() => _err = _em(r, 'Imeshindwa'));
    }
  }

  Future<void> _start() async {
    if (widget.ai) {
      _aiMatch();
      return;
    }
    final r = await _call('/api/debate.php?a=queue_join', {'lang': widget.lang, 'cat': widget.cat});
    if (!mounted) return;
    if (r is Map && r['ok'] == true) {
      if (r['matched'] == true) {
        _room((r['debate_id'] as num).toInt());
        return;
      }
      _t = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
    } else {
      setState(() => _err = _em(r, 'Imeshindwa'));
    }
  }

  Future<void> _poll() async {
    _waited += 3;
    if (_waited >= 45) {
      await _call('/api/debate.php?a=queue_leave', <String, dynamic>{});
      if (mounted) _aiMatch();
      return;
    }
    final r = await _call('/api/debate.php?a=queue_poll');
    if (!mounted) return;
    if (r is Map && r['ok'] == true && r['matched'] == true) {
      _room((r['debate_id'] as num).toInt());
    } else {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Mdahalo wa ${_langName(widget.lang)}')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: _err.isNotEmpty
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_err, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Rudi')),
                ])
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 20),
                  Text(_msg, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16)),
                  if (!widget.ai) ...[
                    const SizedBox(height: 8),
                    Text('Sekunde ${_waited < 45 ? 45 - _waited : 0} kabla ya kuchagua AI'),
                    const SizedBox(height: 16),
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Ghairi')),
                  ],
                ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- CHUMBA CHA MDAHALO

class DebateRoomScreen extends StatefulWidget {
  final int id;
  const DebateRoomScreen({super.key, required this.id});
  @override
  State<DebateRoomScreen> createState() => _RoomState();
}

class _RoomState extends State<DebateRoomScreen> {
  Map<String, dynamic>? _d;
  bool _loading = true;
  String _err = '';
  Timer? _t;
  final FlutterTts _voice = FlutterTts();
  final _HaSwaVoice _own = _HaSwaVoice();
  int _playing = -1;

  Future<void> _say(int i, String text, bool sw) async {
    final same = _playing == i;
    await _own.stop();
    await _voice.stop();
    if (!mounted) return;
    setState(() => _playing = same ? -1 : i);
    if (same) return;
    final ok = await _own.play(text, sw ? 'sw' : 'en');
    if (!mounted || _playing != i) return;
    if (ok) {
      setState(() => _playing = -1);
      return;
    }
    unawaited(_downloadVoice(context));
    if (!sw && await _setVoice(_voice, false)) {
      _voice.setCompletionHandler(() {
        if (mounted) setState(() => _playing = -1);
      });
      await _voice.speak(text);
      return;
    }
    if (!mounted) return;
    setState(() => _playing = -1);
    _sn(context, 'Sauti ya HaSwa inaandaliwa. Ikimaliza kupakuliwa, bonyeza Sikiliza tena.');
  }

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 10), (_) {
      final st = _d?['status'];
      if (_d != null && _d!['my_turn'] != true && (st == 'active' || st == 'judging')) _load();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _voice.stop();
    _own.stop();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await _call('/api/debate.php?a=view&id=${widget.id}');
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

  Future<void> _speak() async {
    final d = _d;
    if (d == null) return;
    await Navigator.push<bool>(context, MaterialPageRoute<bool>(builder: (_) => DebateSpeechScreen(d: d)));
    _load();
  }

  Widget _scoreRow(String label, dynamic a, dynamic b, {bool bold = false}) {
    final st = TextStyle(fontWeight: bold ? FontWeight.w800 : FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        Expanded(flex: 3, child: Text(label, style: st)),
        Expanded(child: Text('${a ?? '-'}', textAlign: TextAlign.center, style: st)),
        Expanded(child: Text('${b ?? '-'}', textAlign: TextAlign.center, style: st)),
      ]),
    );
  }

  List<Widget> _result(Map<String, dynamic> d) {
    final res = d['result'];
    if (res is! Map) return [];
    final mine = res['mine'] is Map ? Map<String, dynamic>.from(res['mine'] as Map) : <String, dynamic>{};
    final th = res['theirs'] is Map ? Map<String, dynamic>.from(res['theirs'] as Map) : <String, dynamic>{};
    final won = res['won'];
    final hasScores = mine['total'] != null;
    final out = <Widget>[];
    out.add(Card(
      color: won == true ? Colors.green.withOpacity(0.12) : null,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(won == true ? 'Umeshinda' : (won == false ? 'Umeshindwa' : 'Sare'),
              style: TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, color: won == true ? Colors.green : null)),
          const SizedBox(height: 8),
          if (!hasScores) const Text('Mdahalo uliisha kwa mpinzani kukosa kuwasilisha hotuba kwa wakati (walkover).'),
          if (hasScores) ...[
            Row(children: const [
              Expanded(flex: 3, child: SizedBox()),
              Expanded(child: Text('Wewe', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700))),
              Expanded(child: Text('Mpinzani', textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700))),
            ]),
            _scoreRow('Hoja (Matter) /40', mine['matter'], th['matter']),
            _scoreRow('Mtindo (Manner) /40', mine['manner'], th['manner']),
            _scoreRow('Mpangilio (Method) /20', mine['method'], th['method']),
            const Divider(),
            _scoreRow('Jumla /100', mine['total'], th['total'], bold: true),
          ],
        ]),
      ),
    ));
    if (hasScores) {
      out.add(Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Maoni ya jaji', style: TextStyle(fontWeight: FontWeight.w800)),
            if ('${mine['strengths'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Ulifanya vizuri:', style: TextStyle(fontWeight: FontWeight.w700)),
              Text('${mine['strengths']}'),
            ],
            if ('${mine['improve'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Boresha:', style: TextStyle(fontWeight: FontWeight.w700)),
              Text('${mine['improve']}'),
            ],
            if ('${res['summary'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('${res['summary']}', style: const TextStyle(fontStyle: FontStyle.italic)),
            ],
          ]),
        ),
      ));
    }
    out.add(OutlinedButton.icon(
      onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => CoachScreen(id: widget.id))),
      icon: const Icon(Icons.school_outlined),
      label: const Text('Kocha wa mdahalo'),
    ));
    final cert = d['cert'];
    if (cert != null) {
      out.add(Card(
        color: Colors.amber.withOpacity(0.15),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.workspace_premium, color: Colors.amber, size: 30),
              SizedBox(width: 10),
              Expanded(child: Text('Umepata cheti cha ubora wa kuzungumza', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                  child: ElevatedButton(onPressed: () => _openCert('$cert'), child: const Text('Fungua cheti'))),
              const SizedBox(width: 8),
              OutlinedButton(
                  onPressed: () => Share.share('$_site/cert.php?c=$cert'), child: const Icon(Icons.ios_share_rounded)),
            ]),
            const SizedBox(height: 6),
            const Text('Kwenye ukurasa wa cheti bonyeza "Chapisha" kisha "Save as PDF".', style: TextStyle(fontSize: 12)),
          ]),
        ),
      ));
    } else if (won == true) {
      out.add(const Padding(
        padding: EdgeInsets.all(8),
        child: Text('Cheti kinatolewa kwa alama 70+ kwa hotuba za sauti ndani ya muda, kimoja kwa siku 7.',
            style: TextStyle(fontSize: 12)),
      ));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final kids = <Widget>[];
    if (_loading && d == null) {
      kids.add(const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator())));
    } else if (d == null) {
      kids.add(Text(_err.isEmpty ? 'Imeshindwa kupakia' : _err));
    } else {
      final status = '${d['status']}';
      final speeches = _lm(d['speeches']);
      kids.add(Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Hoja - ${_langName('${d['lang']}')}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('${d['motion']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text('Upande wako: ${_sideName('${d['my_side']}')}'),
            Text('Mpinzani: ${d['opponent']}'),
          ]),
        ),
      ));
      if (status == 'active') {
        if (d['my_turn'] == true) {
          final t = d['turn'] is Map ? Map<String, dynamic>.from(d['turn'] as Map) : <String, dynamic>{};
          kids.add(Card(
            color: Colors.orange.withOpacity(0.12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Row(children: [
                  Icon(Icons.gavel, color: Colors.orange),
                  SizedBox(width: 8),
                  Text('Chairman', style: TextStyle(fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 6),
                Text('Ni zamu yako. Hotuba ${((d['next_idx'] as num).toInt()) + 1} kati ya 4. '
                    'Utapata dakika ${((t['prep'] as num?)?.toInt() ?? 0) ~/ 60}:${(((t['prep'] as num?)?.toInt() ?? 0) % 60).toString().padLeft(2, '0')} za kujiandaa, kisha sekunde ${t['limit']} za kuzungumza.'),
                const SizedBox(height: 4),
                Text('Una ${_leftText(((d['deadline'] as num).toInt()) - _nowS())} kuanza.', style: const TextStyle(fontSize: 12)),
                const SizedBox(height: 10),
                ElevatedButton.icon(onPressed: _speak, icon: const Icon(Icons.mic), label: const Text('Anza zamu yako')),
              ]),
            ),
          ));
        } else {
          kids.add(Card(
            child: ListTile(
              leading: const Icon(Icons.hourglass_top, color: Colors.orange),
              title: Text('Anasubiriwa ${d['opponent']}'),
              subtitle: Text('Ana ${_leftText(((d['deadline'] as num).toInt()) - _nowS())} kuwasilisha hotuba yake.'),
            ),
          ));
        }
      } else if (status == 'judging') {
        kids.add(Card(
          child: ListTile(
            leading: const CircularProgressIndicator(),
            title: const Text('Jaji anahesabu alama'),
            subtitle: const Text('Vuta chini kuonyesha upya.'),
          ),
        ));
      } else {
        kids.addAll(_result(d));
      }
      kids.add(const SizedBox(height: 8));
      kids.add(const Text('Hotuba', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)));
      if (speeches.isEmpty) kids.add(const Padding(padding: EdgeInsets.all(12), child: Text('Hakuna hotuba bado.')));
      for (int i = 0; i < speeches.length; i++) {
        final s = speeches[i];
        final mine = s['mine'] == true;
        kids.add(Card(
          child: ExpansionTile(
            initiallyExpanded: i == speeches.length - 1,
            title: Text('${(s['idx'] as num).toInt() + 1}. ${_sideName('${s['side']}')}'),
            subtitle: Text('${mine ? 'Wewe' : d['opponent']} - sekunde ${s['secs']} - maneno ${s['words']}'),
            childrenPadding: const EdgeInsets.all(14),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${s['text']}'.isEmpty ? '(hakuna maandishi)' : '${s['text']}'),
              if ('${s['text']}'.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _say(i, '${s['text']}', d['lang'] == 'sw'),
                  icon: Icon(_playing == i ? Icons.stop_circle_outlined : Icons.volume_up_outlined),
                  label: Text(_playing == i ? 'Simamisha' : 'Sikiliza'),
                ),
            ],
          ),
        ));
      }
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Mdahalo')),
      body: RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: kids)),
    );
  }
}

// ---------------------------------------------------------------- HOTUBA (Chairman + Timekeeper)

class DebateSpeechScreen extends StatefulWidget {
  final Map<String, dynamic> d;
  const DebateSpeechScreen({super.key, required this.d});
  @override
  State<DebateSpeechScreen> createState() => _SpeechState();
}

class _SpeechState extends State<DebateSpeechScreen> {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final _HaSwaVoice _own = _HaSwaVoice();
  final _notes = TextEditingController();
  final _typedCtl = TextEditingController();
  Timer? _timer;
  String _phase = 'boot';
  String _err = '';
  String _tk = '';
  String? _locale;
  String _final = '', _partial = '';
  bool _typed = false, _listening = false, _warned = false, _voice = true;
  int _idx = 0, _prep = 0, _limit = 0, _started = 0, _offset = 0, _left = 0, _errCount = 0;
  DateTime? _speechStart;

  String get _lang => widget.d['lang'] == 'sw' ? 'sw' : 'en';
  bool get _sw => _lang == 'sw';
  int get _serverNow => _nowS() + _offset;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _timer?.cancel();
    try {
      _stt.cancel();
    } catch (_) {}
    try {
      _tts.stop();
    } catch (_) {}
    _own.stop();
    _notes.dispose();
    _typedCtl.dispose();
    super.dispose();
  }

  String _chair() {
    final m = '${widget.d['motion']}';
    switch (_idx) {
      case 0:
        return _sw
            ? 'Nidhamu, nidhamu! Karibuni kwenye mdahalo wa leo. Hoja ni: $m. Sasa namkaribisha mzungumzaji wa kwanza wa upande wa Kukubali kuwasilisha hoja zake. Una sekunde $_limit.'
            : 'Order, order! Welcome to today\'s debate. The motion is: $m. I now call upon the first speaker of the Proposition to present their case. You have $_limit seconds.';
      case 1:
        return _sw
            ? 'Asante. Sasa namkaribisha mzungumzaji wa upande wa Kupinga. Una sekunde $_limit.'
            : 'Thank you. I now call upon the first speaker of the Opposition. You have $_limit seconds.';
      case 2:
        return _sw
            ? 'Asante. Sasa upande wa Kukubali unakaribishwa kujibu hoja. Una sekunde $_limit.'
            : 'Thank you. I now call upon the Proposition for their reply speech. You have $_limit seconds.';
      default:
        return _sw
            ? 'Sasa upande wa Kupinga unakaribishwa kutoa jibu la mwisho. Una sekunde $_limit.'
            : 'I now call upon the Opposition for the final reply. You have $_limit seconds.';
    }
  }

  Future<String?> _pickLocale() async {
    final locs = await _stt.locales();
    final ids = locs.map<String>((l) => l.localeId as String).toList();
    final want = _sw
        ? ['sw_TZ', 'sw-TZ', 'sw_KE', 'sw-KE', 'sw']
        : ['en_US', 'en-US', 'en_GB', 'en-GB', 'en_TZ', 'en-TZ', 'en'];
    for (final w in want) {
      for (final id in ids) {
        if (id.toLowerCase() == w.toLowerCase()) return id;
      }
    }
    final p = _sw ? 'sw' : 'en';
    for (final id in ids) {
      if (id.toLowerCase().startsWith(p)) return id;
    }
    return null;
  }

  Future<void> _boot() async {
    final r = await _call('/api/debate.php?a=turn_start', {'id': widget.d['id']});
    if (!mounted) return;
    if (r is! Map || r['ok'] != true) {
      setState(() {
        _phase = 'error';
        _err = _em(r, 'Imeshindwa kuanza zamu');
      });
      return;
    }
    _idx = (r['idx'] as num).toInt();
    _prep = (r['prep'] as num).toInt();
    _limit = (r['limit'] as num).toInt();
    _started = (r['started'] as num).toInt();
    _offset = (r['now'] as num).toInt() - _nowS();
    try {
      final ok = await _stt.initialize(onStatus: _onStatus, onError: _onError);
      if (ok) _locale = await _pickLocale();
      // Simu nyingine hazioroheshi Kiswahili ingawa zinaweza kukitambua
      if (ok && _locale == null && _sw) _locale = 'sw_TZ';
      if (!ok || _locale == null) _typed = true;
    } catch (_) {
      _typed = true;
    }
    if (!mounted) return;
    setState(() => _phase = 'intro');
    await _chairSpeak();
    if (mounted && _phase == 'intro') _toPrep();
  }

  Future<void> _chairSpeak() async {
    if (!_voice) return;
    try {
      if (await _own.play(_chair(), _lang).timeout(const Duration(seconds: 40))) return;
    } catch (_) {
      await _own.stop();
    }
    if (!mounted || _phase != 'intro') return;
    try {
      if (!await _setVoice(_tts, _sw)) return;
      await _tts.awaitSpeakCompletion(true);
      await _tts.speak(_chair()).timeout(const Duration(seconds: 25));
    } catch (_) {}
  }

  void _toPrep() {
    _own.stop();
    _tts.stop();
    _timer?.cancel();
    setState(() => _phase = 'prep');
    _timer = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  Future<void> _bell(int n) async {
    for (int i = 0; i < n; i++) {
      SystemSound.play(SystemSoundType.alert);
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 450));
    }
  }

  void _tick() {
    if (!mounted) return;
    if (_phase == 'prep') {
      final left = (_started + _prep) - _serverNow;
      if (left <= 0) {
        _beginSpeech();
      } else {
        setState(() => _left = left);
      }
    } else if (_phase == 'speak' && _speechStart != null) {
      final ms = DateTime.now().difference(_speechStart!).inMilliseconds;
      final left = (_limit * 1000 - ms + 999) ~/ 1000;
      if (left <= 30 && !_warned && _limit > 35) {
        _warned = true;
        _tk = _sw ? 'Timekeeper: zimebaki sekunde thelathini.' : 'Timekeeper: thirty seconds remaining.';
        _bell(1);
      }
      if (left <= 0) {
        _endSpeech();
      } else {
        setState(() => _left = left);
      }
    }
  }

  void _beginSpeech() {
    if (_phase == 'speak') return;
    _speechStart = DateTime.now();
    _warned = false;
    _tk = _sw ? 'Timekeeper: muda wako unaanza sasa.' : 'Timekeeper: your time starts now.';
    _bell(1);
    setState(() {
      _phase = 'speak';
      _left = _limit;
    });
    if (!_typed) _startListen();
  }

  Future<void> _startListen() async {
    if (_listening || _phase != 'speak' || _typed || _errCount > 25) return;
    _listening = true;
    try {
      await _stt.listen(
        onResult: _onRes,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 12),
        localeId: _locale,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
      );
    } catch (_) {
      _listening = false;
      _errCount++;
    }
  }

  void _onStatus(String s) {
    if ((s == 'done' || s == 'notListening') && _phase == 'speak') {
      _listening = false;
      Future<void>.delayed(const Duration(milliseconds: 300), _startListen);
    }
  }

  void _onError(dynamic e) {
    _listening = false;
    if ('${e.errorMsg}'.contains('language') && _phase == 'speak') {
      _typedCtl.text = ('$_final $_partial').trim();
      setState(() => _typed = true);
      _sn(context, 'Simu haiwezi kutambua sauti ya lugha hii. Andika hotuba yako.');
      return;
    }
    _errCount++;
    if (_phase == 'speak') Future<void>.delayed(const Duration(milliseconds: 600), _startListen);
  }

  void _onRes(dynamic r) {
    final w = '${r.recognizedWords ?? ''}';
    if (r.finalResult == true) {
      if (w.trim().isNotEmpty) _final = ('$_final $w').trim();
      _partial = '';
    } else {
      _partial = w;
    }
    if (mounted) setState(() {});
  }

  Future<void> _endSpeech() async {
    if (_phase != 'speak') return;
    _timer?.cancel();
    final used = _speechStart == null ? _limit : DateTime.now().difference(_speechStart!).inSeconds;
    setState(() {
      _phase = 'sending';
      _tk = _sw ? 'Timekeeper: muda umekwisha.' : 'Timekeeper: time is up.';
    });
    _bell(2);
    try {
      await _stt.stop();
    } catch (_) {}
    await Future<void>.delayed(const Duration(milliseconds: 900));
    final text = _typed ? _typedCtl.text.trim() : ('$_final $_partial').trim();
    await _submit(text, used > _limit ? _limit : used);
  }

  Future<void> _submit(String text, int secs) async {
    final r = await _call('/api/debate.php?a=turn_submit', {
      'id': widget.d['id'],
      'text': text,
      'mode': _typed ? 'text' : 'voice',
      'secs': secs,
    });
    if (!mounted) return;
    if (r is Map && r['ok'] == true) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _phase = 'retry';
        _err = _em(r, 'Imeshindwa kutuma hotuba');
      });
      _lastText = text;
      _lastSecs = secs;
    }
  }

  String _lastText = '';
  int _lastSecs = 0;

  Widget _chairCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.gavel, color: Colors.orange),
          const SizedBox(width: 10),
          Expanded(child: Text(_chair())),
        ]),
      ),
    );
  }

  Widget _motionCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${widget.d['motion']}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Upande wako: ${_sideName('${widget.d['my_side']}')}'),
        ]),
      ),
    );
  }

  Widget _body() {
    switch (_phase) {
      case 'boot':
        return const Center(child: CircularProgressIndicator());
      case 'error':
        return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_err)));
      case 'intro':
        return ListView(padding: const EdgeInsets.all(16), children: [
          _motionCard(),
          _chairCard(),
          if (_typed)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text('Kutambua sauti hakupatikani kwa lugha hii kwenye simu yako. Utaandika hotuba yako, na haitastahili cheti.'),
              ),
            ),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: ElevatedButton(onPressed: _toPrep, child: const Text('Endelea kujiandaa'))),
            IconButton(
              icon: Icon(_voice ? Icons.volume_up : Icons.volume_off),
              onPressed: () {
                setState(() => _voice = !_voice);
                if (!_voice) {
                  _tts.stop();
                  _own.stop();
                }
              },
            ),
          ]),
        ]);
      case 'prep':
        return ListView(padding: const EdgeInsets.all(16), children: [
          _motionCard(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                const Text('Muda wa kujiandaa', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(_mmss(_left < 0 ? 0 : _left), style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w800)),
                LinearProgressIndicator(value: _prep > 0 ? (_left / _prep).clamp(0.0, 1.0) : 0),
              ]),
            ),
          ),
          TextField(
            controller: _notes,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: 'Alama zako za hotuba (hazitumwi)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: _beginSpeech, child: Text('Niko tayari - anza kuzungumza ($_limit s)')),
        ]);
      case 'speak':
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            color: _left <= 30 ? Colors.red.withOpacity(0.10) : null,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Text(_mmss(_left < 0 ? 0 : _left),
                    style: TextStyle(fontSize: 56, fontWeight: FontWeight.w800, color: _left <= 30 ? Colors.red : null)),
                LinearProgressIndicator(value: _limit > 0 ? (_left / _limit).clamp(0.0, 1.0) : 0),
                const SizedBox(height: 8),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.timer, size: 18),
                  const SizedBox(width: 6),
                  Flexible(child: Text(_tk, textAlign: TextAlign.center)),
                ]),
              ]),
            ),
          ),
          if (_typed)
            TextField(
              controller: _typedCtl,
              maxLines: 10,
              decoration: InputDecoration(
                labelText: 'Andika hotuba yako',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.mic, color: _listening ? Colors.red : Colors.grey),
                    const SizedBox(width: 6),
                    Text(_listening ? 'Nakusikiliza...' : 'Inaanza tena...'),
                  ]),
                  const SizedBox(height: 8),
                  Text(('$_final $_partial').trim().isEmpty ? 'Anza kuzungumza.' : ('$_final $_partial').trim()),
                ]),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _endSpeech, child: const Text('Maliza mapema')),
        ]);
      case 'sending':
        return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(_tk),
            const SizedBox(height: 6),
            const Text('Inatuma hotuba yako...'),
          ]),
        );
      default:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_err, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  setState(() => _phase = 'sending');
                  _submit(_lastText, _lastSecs);
                },
                child: const Text('Jaribu kutuma tena'),
              ),
            ]),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Hotuba ${_idx + 1} kati ya 4')),
      body: _body(),
    );
  }
}
