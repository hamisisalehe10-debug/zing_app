import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'api.dart';
import 'lang.dart';
import 'stats.dart';
import 'voicepref.dart';
import 'myvoice.dart';
import 'za_cfg.dart';

const String kHaswaBot =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512">'
    '<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#2F9BE8"/><stop offset="1" stop-color="#0B6AB8"/></linearGradient></defs>'
    '<rect width="512" height="512" rx="130" fill="url(#g)"/>'
    '<g fill="#fff"><rect x="100" y="120" width="70" height="300" rx="35"/><rect x="342" y="120" width="70" height="300" rx="35"/>'
    '<rect x="140" y="200" width="232" height="136" rx="56"/>'
    '<path d="M256 70 L267 106 L303 118 L267 130 L256 166 L245 130 L209 118 L245 106 Z"/></g>'
    '<rect x="176" y="232" width="160" height="68" rx="34" fill="#0F2A44"/>'
    '<circle cx="222" cy="266" r="16" fill="#8FE9FF"/><circle cx="290" cy="266" r="16" fill="#8FE9FF"/></svg>';

enum _L { idle, listening, thinking, talking }

class ZaLiveBar extends StatefulWidget {
  final Future<Map?> Function(String q) onAsk;
  final VoidCallback onClose;
  const ZaLiveBar({super.key, required this.onAsk, required this.onClose});
  @override
  State<ZaLiveBar> createState() => _ZaLiveBarState();
}

class _ZaLiveBarState extends State<ZaLiveBar> {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();
  _L _state = _L.idle;
  bool _ready = false, _big = false;
  bool _sw = tr('en', 'sw') == 'sw';
  String _heard = '';
  int _gen = 0;
  Timer? _pulse;
  Completer<void>? _done;

  @override
  void initState() {
    super.initState();
    _tts.awaitSpeakCompletion(true);
    _tts.setSpeechRate(0.46);
    WidgetsBinding.instance.addPostFrameCallback((_) => _listen());
  }

  @override
  void dispose() {
    _stopAll();
    _player.dispose();
    super.dispose();
  }

  void _set(_L s) {
    if (!mounted) return;
    setState(() => _state = s);
    s == _L.idle ? _pulse?.cancel() : _startPulse();
  }

  Future<Uint8List?> _voiceFor(String text, String voice, String lang) async {
    final own = await MyVoice.synth(text, lang);
    if (own != null) return own;
    if (!ZaCfg.on('voice.fallback')) return null;
    if (!ZaCfg.on('voice.server')) return null;
    return _fetch(text, voice);
  }

  String _idleText() {
    final base = ZaCfg.t('live_idle', 'Tap the mic to talk', 'Gusa mic uzungumze');
    final p = MyVoice.pct.value;
    if (p >= 0 && p < 100) {
      return '$base · ${ZaCfg.t('live_voice_dl', 'HaSwa voice', 'sauti ya HaSwa')} $p%';
    }
    return base;
  }

  void _startPulse() {
    _pulse?.cancel();
    _pulse = Timer.periodic(const Duration(milliseconds: 450), (_) {
      if (mounted) setState(() => _big = !_big);
    });
  }

  Future<void> _stopAll() async {
    _gen++;
    _pulse?.cancel();
    final d = _done;
    if (d != null && !d.isCompleted) d.complete();
    try {
      await _stt.cancel();
      await _tts.stop();
      await _player.stop();
    } catch (_) {}
  }

  Future<void> _listen() async {
    _state = _L.idle;
    await _stopAll();
    if (!mounted) return;
    try {
      _ready = _ready ||
          await _stt.initialize(onError: (_) {
            _set(_L.idle);
          }, onStatus: (x) {
            if (x == 'done' || x == 'notListening') _finish();
          });
    } catch (_) {}
    if (!_ready || !mounted) return;
    _heard = '';
    _set(_L.listening);
    try {
      await _stt.listen(
        onResult: (r) {
          if (mounted) setState(() => _heard = r.recognizedWords);
          if (r.finalResult) _finish();
        },
        pauseFor: const Duration(seconds: 3),
        localeId: _sw ? 'sw_TZ' : 'en_US',
      );
    } catch (_) {
      _set(_L.idle);
    }
  }

  Future<void> _finish() async {
    if (_state != _L.listening) return;
    final q = _heard.trim();
    if (q.length < 2) {
      _set(_L.idle);
      return;
    }
    final my = ++_gen;
    _set(_L.thinking);
    final d = await widget.onAsk(q);
    if (!mounted || my != _gen) return;
    final parts = d?['parts'];
    final say = parts is List
        ? parts
            .map((p) => p is Map ? (p['text'] ?? '').toString() : '')
            .join(' ')
            .replaceAll(RegExp(r'https?://\S+|[*_#`>|]'), '')
            .trim()
        : '';
    if (say.isEmpty) {
      _set(_L.idle);
      return;
    }
    await _speak(say, (d?['lang'] ?? 'en').toString(), my);
  }

  Future<Uint8List?> _fetch(String text, String voice) async {
    try {
      final r = await Api.post('/api/zatts.php', {'text': text, 'voice': voice})
          .timeout(const Duration(seconds: 25));
      final a = (r['audio'] ?? '').toString();
      if (r['ok'] == true && a.isNotEmpty) return base64Decode(a);
    } catch (_) {}
    return null;
  }

  Future<void> _play(Uint8List b) async {
    final done = Completer<void>();
    _done = done;
    final sub = _player.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });
    try {
      await _player.play(BytesSource(b));
      await done.future.timeout(const Duration(seconds: 60), onTimeout: () {});
    } catch (_) {}
    await sub.cancel();
  }

  Future<void> _speak(String say, String lang, int my) async {
    final voice = await VoicePref.get();
    final sentences = say
        .split(RegExp(r'(?<=[.!?])\s+'))
        .where((x) => x.trim().isNotEmpty)
        .toList();
    if (sentences.isEmpty || !mounted || my != _gen) return;
    _set(_L.talking);
    Future<Uint8List?> next = _voiceFor(sentences[0], voice, lang);
    for (var i = 0; i < sentences.length; i++) {
      final cur = next;
      if (i + 1 < sentences.length) next = _voiceFor(sentences[i + 1], voice, lang);
      final audio = await cur;
      if (!mounted || my != _gen) return;
      if (audio != null) {
        await _play(audio);
      } else if (ZaCfg.on('voice.fallback')) {
        try {
          await _tts.setLanguage(lang == 'sw' ? 'sw-TZ' : 'en-GB');
          await _tts.speak(sentences[i]);
        } catch (_) {}
      }
      if (!mounted || my != _gen) return;
    }
    await _listen();
  }

  String _status() {
    return _state == _L.listening
        ? (_heard.isEmpty
            ? ZaCfg.t('live_listen', 'Listening…', 'Nakusikiliza…')
            : _heard)
        : _state == _L.thinking
            ? ZaCfg.t('live_think', 'Thinking…', 'Ninafikiri…')
            : _state == _L.talking
                ? ZaCfg.t('live_talk', 'Tap the mic to interrupt',
                    'Gusa mic kunikatiza')
                : _idleText();
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF10273D);
    final micOn = _state == _L.listening;
    return Container(
      color: const Color(0xFFF5F4ED),
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
        decoration: BoxDecoration(
            color: const Color(0xFFEFEDE4),
            borderRadius: BorderRadius.circular(30)),
        child: Row(children: [
          AnimatedScale(
              scale: _state != _L.idle && _big ? 1.18 : 1,
              duration: const Duration(milliseconds: 400),
              child: SvgPicture.string(kHaswaBot, width: 32, height: 32)),
          const SizedBox(width: 10),
          Expanded(
                      child: ValueListenableBuilder<int>(
                          valueListenable: MyVoice.pct,
                          builder: (_, __, ___) => Text(_status(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, color: micOn ? ink : const Color(0xFF6B7785)))),
                    ),
          TextButton(
              onPressed: () {
                _sw = !_sw;
                _listen();
              },
              child: Text(_sw ? 'SW' : 'EN')),
          IconButton(
              onPressed: _state == _L.thinking ? null : _listen,
              icon: Icon(micOn ? Icons.mic : Icons.mic_none, color: ink)),
          IconButton(
              onPressed: widget.onClose,
              icon: const Icon(Icons.close_rounded, color: ink)),
        ]),
      ),
    );
  }
}
