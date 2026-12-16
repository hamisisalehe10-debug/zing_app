import 'myvoice.dart';
import 'za_icons.dart';
import 'za_cfg.dart';
import 'stats.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'api.dart';
import 'voicepref.dart';

// ---------------------------------------------------------------------------
// ZA Live: a glowing orb with moving blue clouds. It listens, thinks and talks.
// Brain: /api/zalive.php   Voice out: phone TTS   Voice in: phone speech-to-text
// ---------------------------------------------------------------------------

enum _S { idle, listening, thinking, talking }

double _cl(double v, [double lo = 0.0, double hi = 1.0]) =>
    v < lo ? lo : (v > hi ? hi : v);

class _OrbModel extends ChangeNotifier {
  double phase = 0.0; // time that speeds up / slows down with the state
  double speed = 0.35;
  double level = 0.0; // how strongly the orb reacts (0..1)
  double glow = 0.0; // outer glow and rings
  double pulse = 0.0; // set on every spoken word
  double mic = 0.0;
  int mode = 0;
  Color tint = const Color(0xFF3B6CEB); // set from the microphone level
  void tick() => notifyListeners();
}

class _OrbPainter extends CustomPainter {
  final _OrbModel m;
  _OrbPainter(this.m) : super(repaint: m);

  @override
  void paint(Canvas c, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final base = math.min(size.width, size.height) * 0.30;
    final t = m.tint;
    final r = base * (1.0 + 0.035 * math.sin(m.phase * 1.3) + 0.14 * m.level);
    final center = Offset(cx, cy);

    c.drawCircle(
        center,
        r * 1.1,
        Paint()
          ..color = t.withAlpha((40 + 110 * m.glow).round())
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 26 + 24 * m.level));

    if (m.glow > 0.05) {
      for (var i = 0; i < 3; i++) {
        final k = ((m.phase * 0.4) + i / 3.0) % 1.0;
        c.drawCircle(
            center,
            r * (1.04 + 0.55 * k),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.0
              ..color = t.withAlpha((110 * (1 - k) * m.glow).round()));
      }
    }

    final rect = Rect.fromCircle(center: center, radius: r);
    c.save();
    c.clipPath(Path()..addOval(rect));
    c.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              t,
              Color.lerp(t, Colors.white, 0.30)!,
              Color.lerp(t, Colors.white, 0.84)!,
              Color.lerp(t, Colors.white, 0.62)!,
            ],
            stops: const [0.0, 0.34, 0.64, 1.0],
          ).createShader(rect));

    final a = m.phase * 0.8;
    final lc = Offset(
        cx + r * 0.32 * math.cos(a), cy + r * 0.28 * math.sin(a * 1.3));
    final lr = r * 0.6;
    c.drawCircle(
        lc,
        lr,
        Paint()
          ..shader = RadialGradient(colors: [
            Colors.white.withAlpha(80),
            Colors.white.withAlpha(0)
          ]).createShader(Rect.fromCircle(center: lc, radius: lr)));

    c.drawOval(
        Rect.fromCenter(
            center: Offset(cx - r * 0.28, cy - r * 0.55),
            width: r * 0.9,
            height: r * 0.34),
        Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.09)
          ..color = const Color(0x55FFFFFF));
    c.restore();

    c.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = const Color(0x40FFFFFF));

    if (m.mode == 2) {
      final rr = r * 1.14;
      final sweep = SweepGradient(
        colors: [t.withAlpha(0), t],
        transform: GradientRotation(m.phase * 2.2),
      ).createShader(Rect.fromCircle(center: center, radius: rr));
      c.drawCircle(
          center,
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round
            ..shader = sweep);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) => false;
}

class ZaLivePage extends StatefulWidget {
  final VoidCallback? onClose;
  const ZaLivePage({super.key, this.onClose});
  @override
  State<ZaLivePage> createState() => _ZaLivePageState();
}

class _ZaLivePageState extends State<ZaLivePage>
    with SingleTickerProviderStateMixin {
  final _OrbModel _model = _OrbModel();
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _ctl = TextEditingController();
  final math.Random _rnd = math.Random();
  final AudioPlayer _player = AudioPlayer();
  final ScrollController _sc = ScrollController();
  Timer? _pulseT;
  Completer<void>? _playDone;
  bool _userScrolled = false;

  late final Ticker _ticker;
  Duration _last = Duration.zero;
  DateTime _lastWord = DateTime.fromMillisecondsSinceEpoch(0);

  _S _state = _S.idle;
  bool _sttReady = false;
  bool _live = true; // keep listening after ZA finishes talking
  bool _sw = false; // false = English, true = Kiswahili
  String _heard = '';
  String _caption = 'Gusa duara uzungumze na HaSwa AI';
  int _gen = 0; // cancels old speaking loops

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
    _initTts();
    MyVoice.prepare();
  }

  Future<void> _initTts() async {
    try {
      await _tts.awaitSpeakCompletion(true);
      await _tts.setSpeechRate(0.46);
      await _tts.setPitch(1.0);
      _tts.setProgressHandler((String text, int start, int end, String word) {
        _model.pulse = 0.55 + 0.45 * _rnd.nextDouble();
        _lastWord = DateTime.now();
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _gen++;
    _pulseT?.cancel();
    try {
      _player.stop();
    } catch (_) {}
    _player.dispose();
    _sc.dispose();
    _ticker.dispose();
    try {
      _tts.stop();
    } catch (_) {}
    try {
      _stt.cancel();
    } catch (_) {}
    _ctl.dispose();
    super.dispose();
  }

  void _onTick(Duration d) {
    final dt = _cl((d - _last).inMicroseconds / 1e6, 0.0, 0.1);
    _last = d;
    var tSpeed = 0.35;
    var tAmp = 0.0;
    var tGlow = 0.0;
    switch (_state) {
      case _S.idle:
        break;
      case _S.listening:
        tSpeed = 0.9;
        tAmp = _model.mic * 0.9;
        tGlow = 1.0;
        break;
      case _S.thinking:
        tSpeed = 2.0;
        tAmp = 0.16 + 0.1 * math.sin(_model.phase * 5);
        tGlow = 0.4;
        break;
      case _S.talking:
        tSpeed = 1.3;
        final fresh = DateTime.now().difference(_lastWord).inMilliseconds < 380;
        tAmp = fresh ? _model.pulse : (0.2 + 0.2 * math.sin(_model.phase * 12).abs());
        tGlow = 0.6;
        break;
    }
    _model.pulse *= math.exp(-dt * 6);
    _model.mic *= math.exp(-dt * 3);
    _model.speed += (tSpeed - _model.speed) * _cl(dt * 3.0);
    _model.phase += dt * _model.speed;
    _model.level += (tAmp - _model.level) * _cl(dt * 12.0);
    _model.glow += (tGlow - _model.glow) * _cl(dt * 4.0);
    _model.tick();
  }

  void _set(_S s, [String? caption]) {
    if (!mounted) return;
    if (caption != null && s != _S.talking) _userScrolled = false;
    setState(() {
      _state = s;
      if (caption != null) _caption = caption;
    });
    if (caption != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_sc.hasClients || _userScrolled) return;
        _sc.animateTo(_sc.position.maxScrollExtent,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOut);
      });
    }
  }

  Future<void> _stopAll() async {
    _gen++;
    _pulseT?.cancel();
    final pd = _playDone;
    if (pd != null && !pd.isCompleted) pd.complete();
    try {
      await _player.stop();
    } catch (_) {}
    try {
      await _tts.stop();
    } catch (_) {}
    try {
      await _stt.cancel();
    } catch (_) {}
  }

  Future<void> _tapOrb() async {
    HapticFeedback.selectionClick();
    if (_state == _S.listening) {
      await _stopAll();
      _set(_S.idle, 'Gusa duara uzungumze na HaSwa AI');
    } else {
      await _listen();
    }
  }

  Future<void> _listen() async {
    await _stopAll();
    if (!_sttReady) {
      try {
        _sttReady = await _stt.initialize(
          onError: (e) {
            if (_state == _S.listening) {
              _set(_S.idle, 'Sikusikia vizuri. Gusa duara ujaribu tena.');
            }
          },
          onStatus: (s) {
            if ((s == 'done' || s == 'notListening') &&
                _state == _S.listening) {
              _finishListening();
            }
          },
        );
      } catch (_) {
        _sttReady = false;
      }
    }
    if (!_sttReady) {
      _set(_S.idle,
          'Maikrofoni haipatikani. Ruhusu maikrofoni kwenye mipangilio ya simu, au andika swali chini.');
      return;
    }
    _heard = '';
    _set(_S.listening, 'Nakusikiliza...');
    try {
      await _stt.listen(
        onResult: (r) {
          _heard = r.recognizedWords;
          if (_heard.isNotEmpty && mounted) {
            setState(() => _caption = _heard);
          }
          if (r.finalResult) _finishListening();
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        localeId: _sw ? 'sw_TZ' : 'en_US',
        onSoundLevelChange: (db) {
          _model.mic = _cl((db + 2) / 12);
        },
      );
    } catch (_) {
      _set(_S.idle, 'Sikusikia vizuri. Gusa duara ujaribu tena.');
    }
  }

  bool _finishing = false;
  Future<void> _finishListening() async {
    if (_finishing || _state != _S.listening) return;
    _finishing = true;
    try {
      await _stt.stop();
    } catch (_) {}
    final q = _heard.trim();
    _finishing = false;
    if (q.isEmpty) {
      _set(_S.idle, 'Sikusikia kitu. Gusa duara ujaribu tena.');
      return;
    }
    await _ask(q);
  }

  Future<void> _ask(String q) async {
    final my = ++_gen;
    _set(_S.thinking, q);
    Map<String, dynamic> r;
    try {
      r = await Api.post('/api/zalive.php', {'q': q});
    } catch (_) {
      r = {'ok': false, 'error': 'Hakuna mtandao. Jaribu tena.'};
    }
    if (!mounted || my != _gen) return;
    if (r['ok'] == true && (r['say'] ?? '').toString().trim().isNotEmpty) {
      await _speak(r['say'].toString(), (r['lang'] ?? 'en').toString(), my);
    } else {
      _set(_S.idle, (r['error'] ?? 'HaSwa AI ina tatizo kidogo. Jaribu tena.').toString());
    }
  }

  Future<void> _setLang(String lang) async {
    final want = lang == 'sw'
        ? ['sw-TZ', 'sw-KE', 'sw']
        : ['en-GB', 'en-US'];
    for (final l in want) {
      try {
        final ok = await _tts.isLanguageAvailable(l);
        if (ok == true || ok == 1) {
          await _tts.setLanguage(l);
          return;
        }
      } catch (_) {}
    }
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

  List<String> _split(String say) {
    final out = <String>[];
    for (final part in say.split(RegExp(r'(?<=[.!?])\s+'))) {
      var t = part.trim();
      while (t.length > 220) {
        var cut = t.lastIndexOf(RegExp(r'[,;:]\s'), 220);
        if (cut < 60) cut = t.lastIndexOf(' ', 220);
        if (cut < 60) cut = 220;
        out.add(t.substring(0, cut + 1).trim());
        t = t.substring(cut + 1).trim();
      }
      if (t.isNotEmpty) out.add(t);
    }
    return out;
  }

  Future<void> _playBytes(Uint8List b) async {
    final done = Completer<void>();
    _playDone = done;
    final sub = _player.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });
    _pulseT?.cancel();
    _pulseT = Timer.periodic(const Duration(milliseconds: 140), (_) {
      _model.pulse = 0.45 + 0.55 * _rnd.nextDouble();
      _lastWord = DateTime.now();
    });
    try {
      await _player.play(BytesSource(b));
      await done.future.timeout(const Duration(seconds: 60), onTimeout: () {});
    } catch (_) {}
    _pulseT?.cancel();
    await sub.cancel();
  }

  Future<Uint8List?> _voiceFor(String text, String voice, String lang) async {
    if (lang == 'sw') {
      final b = await MyVoice.synth(text);
      if (b != null) return b;
    }
    return _fetch(text, voice);
  }

  Future<void> _speak(String say, String lang, int my) async {
    final voice = await VoicePref.get();
    final sentences = _split(say);
    if (sentences.isEmpty) return;
    var shown = '';
    var langSet = false;
    Future<Uint8List?> next = _voiceFor(sentences[0], voice, lang);
    for (var i = 0; i < sentences.length; i++) {
      if (!mounted || my != _gen) return;
      final cur = next;
      if (i + 1 < sentences.length) next = _voiceFor(sentences[i + 1], voice, lang);
      final audio = await cur;
      if (!mounted || my != _gen) return;
      shown = shown.isEmpty ? sentences[i] : '$shown ${sentences[i]}';
      _set(_S.talking, shown);
      if (audio != null) {
        await _playBytes(audio);
      } else {
        if (!langSet) {
          await _setLang(lang);
          langSet = true;
        }
        try {
          await _tts.speak(sentences[i]);
        } catch (_) {}
      }
    }
    if (!mounted || my != _gen) return;
    _set(_S.idle);
    if (_live) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted && my == _gen && _state == _S.idle) _listen();
    }
  }

  Future<void> _send() async {
    final q = _ctl.text.trim();
    if (q.isEmpty) return;
    _ctl.clear();
    FocusScope.of(context).unfocus();
    await _stopAll();
    await _ask(q);
  }

  Widget _chip(IconData icon, String label, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: on ? const Color(0xFFE8EEFF) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
              color: on ? const Color(0xFF4676E8) : const Color(0xFFE2E5EC)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon,
              size: 18,
              color: on ? const Color(0xFF3B6CEB) : const Color(0xFF6B7385)),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: on ? const Color(0xFF3B6CEB) : const Color(0xFF6B7385))),
        ]),
      ),
    );
  }

  Widget _captionBox() => ShaderMask(
        shaderCallback: (r) => const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x00FFFFFF), Color(0xFFFFFFFF), Color(0xFFFFFFFF)],
          stops: [0.0, 0.22, 1.0],
        ).createShader(r),
        blendMode: BlendMode.dstIn,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n is ScrollUpdateNotification && n.dragDetails != null) {
              _userScrolled = n.metrics.pixels < n.metrics.maxScrollExtent - 12;
            }
            return false;
          },
          child: LayoutBuilder(
            builder: (c, box) => SingleChildScrollView(
              controller: _sc,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(0, 28, 0, 6),
              child: ConstrainedBox(
                constraints:
                    BoxConstraints(minHeight: math.max(0.0, box.maxHeight - 34)),
                child: Center(
                  child: Text(
                    _caption,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 18,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1B2540)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _gemBg() {
    Color hx(String k, Color d) {
      final m = RegExp(r'^#?([0-9a-fA-F]{6})$').firstMatch(ZaCfg.s(k, ''));
      return m == null ? d : Color(int.parse('FF${m.group(1)}', radix: 16));
    }

    return ValueListenableBuilder<Color>(
      valueListenable: ZTheme.accent,
      builder: (_, ac, __) => AnimatedBuilder(
        animation: _model,
        builder: (_, __) {
          final c1 = hx('live_c1', ac);
          final c2 = hx('live_c2',
              Color.lerp(ac, const Color(0xFF9B6BFF), 0.6) ?? ac);
          final a = _cl(0.30 +
              0.55 * _cl(_model.glow) +
              (_state == _S.listening ? 0.10 : 0.0));
          return Stack(children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.alphaBlend(
                          c1.withAlpha(14), const Color(0xFFFAFAFA)),
                      Color.alphaBlend(
                          c1.withAlpha(46), const Color(0xFFF2F6FD)),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: -80,
              right: -80,
              bottom: -170,
              height: 460,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.center,
                    radius: 0.5,
                    colors: [
                      c1.withAlpha((255 * a).round()),
                      c2.withAlpha((120 * a).round()),
                      c2.withAlpha(0),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final listening = _state == _S.listening;
    _model.mode = _state.index;
    _model.tint = ZTheme.accent.value;
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: _gemBg()),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 236),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _tapOrb,
                  child: CustomPaint(painter: _OrbPainter(_model)),
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              top: 10,
              child: Row(children: [
                _chip(Icons.graphic_eq_rounded, 'Live', _live, () {
                  setState(() => _live = !_live);
                }),
                const Spacer(),
                _chip(Icons.language_rounded, _sw ? 'Kiswahili' : 'English',
                    true, () {
                  setState(() => _sw = !_sw);
                }),
              ]),
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 92,
              height: 140,
              child: _captionBox(),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 14,
              child: Row(children: [
                Expanded(
                  child: Container(
                    height: 56,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: const [
                        BoxShadow(color: Color(0x14000000), blurRadius: 12)
                      ],
                    ),
                    child: TextField(
                      controller: _ctl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'Uliza HaSwa AI...',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: _tapOrb,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: listening ? ZTheme.accent.value : Colors.white,
                      boxShadow: const [
                        BoxShadow(color: Color(0x14000000), blurRadius: 12)
                      ],
                    ),
                    child: ZaIco('mic', color: listening ? Colors.white : const Color(0xFF1B2540)),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () async {
                    await _stopAll();
                    if (mounted) {
      if (widget.onClose != null) {
        widget.onClose!();
      } else {
        Navigator.of(context).pop();
      }
    }
                  },
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFF111111)),
                    child: const ZaIco('close', color: Colors.white),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
