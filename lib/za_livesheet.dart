import 'dart:async';
import 'dart:math' as math;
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
import 'za_livebar.dart' show kHaswaBot;
import 'package:google_fonts/google_fonts.dart';


enum _L { idle, listening, thinking, talking }

class ZaLiveSheet extends StatefulWidget {
  final Future<Map?> Function(String q) onAsk;
  final VoidCallback onClose;
  const ZaLiveSheet({super.key, required this.onAsk, required this.onClose});
  @override
  State<ZaLiveSheet> createState() => _ZaLiveSheetState();
}

class _ZaLiveSheetState extends State<ZaLiveSheet> with SingleTickerProviderStateMixin {
  late final AnimationController _flow =
      AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();
  _L _state = _L.idle;
  bool _ready = false, _big = false;
  bool _sw = tr('en', 'sw') == 'sw';
  String _heard = '';
  String _note = '';
  final List<List<dynamic>> _log = [];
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
    _flow.dispose();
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
          await _stt.initialize(onError: (e) {
            final m = e.errorMsg;
            _note = (m.contains('no_match') || m.contains('timeout'))
                ? tr("I didn't hear anything. Tap the mic and speak.",
                    'Sikusikia kitu. Gusa mic na uzungumze.')
                : (m.contains('language')
                    ? tr('This phone cannot recognise this language.',
                        'Simu hii haitambui lugha hii.')
                    : m);
            _set(_L.idle);
          }, onStatus: (x) {
            if (x == 'done' || x == 'notListening') _finish();
          });
    } catch (_) {}
    if (!_ready || !mounted) return;
    _heard = '';
    _note = '';
    final loc = await _pickLocale();
    if (_sw && loc == null) {
      _note = tr('This phone cannot recognise Swahili speech. Try English.',
          'Simu hii haitambui sauti ya Kiswahili. Jaribu English.');
      _set(_L.idle);
      return;
    }
    _set(_L.listening);
    try {
      await _stt.listen(
        onResult: (r) {
          if (mounted) setState(() => _heard = r.recognizedWords);
          if (r.finalResult) _finish();
        },
        pauseFor: const Duration(seconds: 3),
        localeId: loc,
      );
    } catch (_) {
      _set(_L.idle);
    }
  }

  Future<String?> _pickLocale() async {
    try {
      final ls = await _stt.locales();
      final prefs = _sw
          ? ['sw_TZ', 'sw-TZ', 'sw_KE', 'sw-KE']
          : ['en_US', 'en-US', 'en_GB', 'en-GB'];
      for (final p in prefs) {
        for (final l in ls) {
          if (l.localeId == p) return l.localeId;
        }
      }
      final want = _sw ? 'sw' : 'en';
      for (final l in ls) {
        if (l.localeId.toLowerCase().startsWith(want)) return l.localeId;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _finish() async {
    if (_state != _L.listening) return;
    final q = _heard.trim();
    if (q.length < 2) {
      _note = tr("I didn't hear anything. Tap the mic and speak.",
          'Sikusikia kitu. Gusa mic na uzungumze.');
      _set(_L.idle);
      return;
    }
    final my = ++_gen;
    _set(_L.thinking);
    _log.add([true, q]);
    if (mounted) setState(() {});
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
    _log.add([false, say]);
    if (mounted) setState(() {});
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

  Widget _blob(Alignment a, double r, Color c, int ms) => AnimatedContainer(
      duration: Duration(milliseconds: ms),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
          gradient: RadialGradient(center: a, radius: r, colors: [c, c.withOpacity(0)])));

  Widget _glowLayer(bool on) {
    final talk = _state == _L.talking;
    final amp = talk
        ? 1.0
        : _state == _L.listening
            ? 0.72
            : _state == _L.thinking
                ? 0.55
                : 0.3;
    return AnimatedBuilder(
        animation: _flow,
        builder: (context, _) {
          final t = _flow.value * 2 * math.pi;
          Widget blob(double ph, int sp, Color c, double r) {
            final x = math.sin(t * sp + ph) * 0.8;
            final y = 1.12 + math.cos(t * sp + ph * 1.3) * (talk ? 0.26 : 0.1);
            final rad = r * (0.92 + (talk ? 0.22 : 0.08) * math.sin(t * 2 + ph));
            return DecoratedBox(
                decoration: BoxDecoration(
                    gradient: RadialGradient(
                        center: Alignment(x, y),
                        radius: rad,
                        colors: [c.withOpacity(0.62 * amp), c.withOpacity(0)])),
                child: const SizedBox.expand());
          }

          return Stack(children: [
            blob(0.0, 1, const Color(0xFF2F8FE8), 0.95),
            blob(2.1, 2, const Color(0xFF1FC2C9), 0.8),
            blob(4.2, 3, const Color(0xFF8E6BD8), 0.72),
            blob(5.5, 1, const Color(0xFFFF9A6B), 0.62),
          ]);
        });
  }

  Widget _bars() {
    const a = [9.0, 18.0, 26.0, 18.0, 9.0];
    const b = [22.0, 11.0, 18.0, 25.0, 12.0];
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var k = 0; k < 5; k++)
        AnimatedContainer(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOut,
            width: 4.5,
            height: _big ? b[k] : a[k],
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(3))),
    ]);
  }

  Widget _orb() {
    final on = _state == _L.listening || _state == _L.talking;
    return GestureDetector(
        onTap: _state == _L.thinking ? null : _listen,
        child: AnimatedContainer(
            duration: const Duration(milliseconds: 700),
            width: 74,
            height: 74,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: _state == _L.thinking
                        ? const [Color(0xFF8E6BD8), Color(0xFF4F7FD8)]
                        : const [Color(0xFF2F9BE8), Color(0xFF1FB5C9)]),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF2F9BE8).withOpacity(on ? 0.55 : 0.25),
                      blurRadius: on ? 38 : 16,
                      spreadRadius: on ? 8 : 0)
                ]),
            child: Center(
                child: _state == _L.thinking
                    ? const SizedBox(
                        width: 30,
                        height: 30,
                        child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                    : on
                        ? _bars()
                        : const Icon(Icons.mic_rounded, size: 32, color: Colors.white))));
  }

  Widget _circle(Widget child, {Color bg = const Color(0xFF262624), VoidCallback? onTap, double size = 52}) =>
      GestureDetector(
          onTap: onTap,
          child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Center(child: child)));

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFF0B79C7);
    final active = _state != _L.idle;
    final glow = _state == _L.thinking ? const Color(0xFF5B6B80) : const Color(0xFF2F8FD8);
    final items = <Widget>[];
    for (var k = _log.length - 1; k >= 0; k--) {
      final me = _log[k][0] == true;
      final fade = (_log.length - 1 - k) < 2 ? 1.0 : 0.45;
      final text = _log[k][1].toString();
      items.add(Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: me
              ? Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                          color: const Color(0xFF1B2B40).withOpacity(fade),
                          borderRadius: BorderRadius.circular(28)),
                      child: Text(text, style: TextStyle(fontSize: 18, color: Colors.white.withOpacity(fade)))))
              : Opacity(
                  opacity: fade,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                        padding: const EdgeInsets.only(top: 5, right: 12),
                        child: SvgPicture.string(kHaswaBot, width: 22, height: 22)),
                    Expanded(
                        child: Text(text,
                            style: GoogleFonts.sourceSerif4(fontSize: 20, height: 1.45, color: Colors.white))),
                  ]))));
    }
    return Material(
      color: const Color(0xFF141413),
      child: Stack(children: [
        Positioned(left: 0, right: 0, bottom: 0, height: 560, child: _glowLayer(active)),
        SafeArea(
            child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(children: [
                SvgPicture.string(kHaswaBot, width: 30, height: 30),
                const SizedBox(width: 10),
                Text('HaSwa', style: GoogleFonts.sourceSerif4(fontSize: 20, color: Colors.white)),
                const Spacer(),
              ])),
          Expanded(
              child: ListView(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                  children: [
                if (_state == _L.listening && _heard.isNotEmpty)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Text(_heard,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.sourceSerif4(
                              fontSize: 22, fontStyle: FontStyle.italic, color: Colors.white70))),
                if (_state == _L.idle && (_note.isNotEmpty || _log.isEmpty))
                  Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Text(_note.isNotEmpty ? _note : _status(),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.sourceSerif4(fontSize: 17, color: Colors.white54))),
                if (_state == _L.thinking)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Text(_status(),
                          textAlign: TextAlign.center,
                          style: GoogleFonts.sourceSerif4(
                              fontSize: 20, fontStyle: FontStyle.italic, color: Colors.white54))),
                ...items,
              ])),
          Padding(
              padding: const EdgeInsets.only(top: 6, bottom: 26),
              child: AnimatedScale(
                  scale: _state == _L.listening && _big ? 1.1 : 1,
                  duration: const Duration(milliseconds: 1100),
                  curve: Curves.easeInOut,
                  child: _orb())),
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: Row(children: [
                GestureDetector(
                    onTap: () {
                      _sw = !_sw;
                      _listen();
                    },
                    child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(color: const Color(0xFF262624), borderRadius: BorderRadius.circular(26)),
                        child: Row(children: [
                          Text(_sw ? 'Kiswahili' : 'English', style: const TextStyle(fontSize: 17, color: Colors.white)),
                          const SizedBox(width: 8),
                          const Icon(Icons.unfold_more_rounded, size: 20, color: Colors.white70),
                        ]))),
                const Spacer(),
                _circle(const Icon(Icons.close_rounded, size: 28, color: Color(0xFF141413)),
                    bg: Colors.white, onTap: widget.onClose),
              ])),
        ])),
      ]),
    );
  }
}
