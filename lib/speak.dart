import 'stats.dart';
import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'api.dart';

class _Voice {
  static final Map<String, Set<int>> _have = {};
  static AudioPlayer? _player;
  static FlutterTts? _tts;
  static StreamSubscription<void>? _sub;
  static _SpeakState? active;

  static AudioPlayer get player => _player ??= AudioPlayer();
  static FlutterTts get tts => _tts ??= FlutterTts();

  static Future<Set<int>> have(String lid) async {
    final c = _have[lid];
    if (c != null) return c;
    try {
      final r = await http
          .get(Uri.parse(
              '$baseUrl/api/audio.php?lesson=${Uri.encodeComponent(lid)}'))
          .timeout(const Duration(seconds: 6));
      if (r.statusCode == 200) {
        final j = jsonDecode(r.body);
        final s = <int>{};
        if (j is List) {
          for (final x in j) {
            if (x is num) s.add(x.toInt());
          }
        }
        _have[lid] = s;
        return s;
      }
    } catch (_) {}
    return <int>{};
  }

  static Future<void> stopAll({bool reset = true}) async {
    await _sub?.cancel();
    _sub = null;
    try {
      await _player?.stop();
    } catch (_) {}
    try {
      await _tts?.stop();
    } catch (_) {}
    final a = active;
    active = null;
    if (reset) a?._reset();
  }

  static Future<bool> playUrl(String url, void Function() done) async {
    try {
      _sub = player.onPlayerComplete.listen((_) => done());
      await player.play(UrlSource(url));
      return true;
    } catch (_) {
      await _sub?.cancel();
      _sub = null;
      return false;
    }
  }

  static Future<bool> speak(String text, void Function() done) async {
    try {
      await tts.setLanguage('en-GB');
      await tts.setSpeechRate(0.45);
      tts.setCompletionHandler(done);
      tts.setCancelHandler(done);
      final r = await tts.speak(text);
      return r == 1;
    } catch (_) {
      return false;
    }
  }
}

class SpeakButton extends StatefulWidget {
  final String lessonId, text;
  final int index;
  const SpeakButton(
      {super.key,
      required this.lessonId,
      required this.index,
      required this.text});
  @override
  State<SpeakButton> createState() => _SpeakState();
}

class _SpeakState extends State<SpeakButton> {
  bool playing = false, loading = false;

  void _reset() {
    if (mounted) {
      setState(() {
        playing = false;
        loading = false;
      });
    }
  }

  void _finished() {
    if (_Voice.active == this) _Voice.active = null;
    _reset();
  }

  @override
  void dispose() {
    if (_Voice.active == this) _Voice.stopAll(reset: false);
    super.dispose();
  }

  Future<void> _toggle() async {
    if (playing || loading) {
      await _Voice.stopAll();
      return;
    }
    await _Voice.stopAll();
    _Voice.active = this;
    setState(() => loading = true);
    var ok = false;
    final have = await _Voice.have(widget.lessonId);
    if (!mounted || _Voice.active != this) return;
    if (have.contains(widget.index)) {
      final id = Uri.encodeComponent('${widget.lessonId}-${widget.index}');
      ok = await _Voice.playUrl('$baseUrl/api/audio.php?id=$id', _finished);
    }
    if (!ok) {
      ok = await _Voice.speak(
          widget.text.replaceAll(RegExp(r'[\$\\]'), ''), _finished);
    }
    if (!mounted || _Voice.active != this) return;
    setState(() {
      loading = false;
      playing = ok;
    });
    if (!ok) _Voice.active = null;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: _toggle,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
              color: const Color(0xFFDDF4FF),
              border: Border.all(color: const Color(0xFF84D8FF), width: 2),
              borderRadius: BorderRadius.circular(14)),
          child: loading
              ? Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                      strokeWidth: 3, color: ZTheme.accent.value))
              : Icon(playing ? Icons.graphic_eq_rounded : Icons.volume_up_rounded,
                  color: ZTheme.accent.value, size: 28),
        ),
      );
}
