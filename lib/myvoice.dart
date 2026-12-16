import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as so;
import 'api.dart';

/// Sauti ya HaSwa (Kiswahili) inayotengenezwa ndani ya simu.
class MyVoice {
  static SendPort? _port;
  static Future<void>? _init;
  static String _dir = '';
  static int _n = 0;

  static Future<void> prepare() => _init ??= _start();

  static Future<void> _start() async {
    try {
      _dir = '${(await getApplicationSupportDirectory()).path}/haswa_voice_v1';
      await Directory(_dir).create(recursive: true);
      await _download('tokens.txt');
      await _download('model.onnx');
      final rx = ReceivePort();
      await Isolate.spawn(_worker, <Object>[rx.sendPort, _dir]);
      final first = await rx.first;
      if (first is SendPort) {
        _port = first;
        return;
      }
    } catch (_) {}
    _init = null; // jaribu tena wakati mwingine
  }

  static Future<void> _download(String name) async {
    final file = File('$_dir/$name');
    if (await file.exists()) return;
    final client = http.Client();
    try {
      final res = await client
          .send(http.Request('GET', Uri.parse('$baseUrl/voice/$name')));
      if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
      final part = File('${file.path}.part');
      await res.stream.pipe(part.openWrite());
      final want = res.contentLength;
      if (want != null && await part.length() != want) {
        throw Exception('incomplete');
      }
      await part.rename(file.path);
    } finally {
      client.close();
    }
  }

  static Future<Uint8List?> synth(String text) async {
    final port = _port;
    if (port == null) return null;
    try {
      final path = '$_dir/say_${_n++}.wav';
      final reply = ReceivePort();
      port.send(<Object>[_clean(text), path, reply.sendPort]);
      final ok = await reply.first.timeout(const Duration(seconds: 30));
      if (ok != true) return null;
      final file = File(path);
      final bytes = await file.readAsBytes();
      await file.delete();
      return bytes;
    } catch (_) {
      return null;
    }
  }

  static String _clean(String t) => t
      .replaceAll(RegExp(r'[*_#`$\\]'), ' ')
      .replaceAllMapped(
          RegExp(r'\d+'), (m) => ' ${_number(m[0]!)} ');

  static const _ones = [
    'sifuri', 'moja', 'mbili', 'tatu', 'nne',
    'tano', 'sita', 'saba', 'nane', 'tisa'
  ];
  static const _tens = [
    '', 'kumi', 'ishirini', 'thelathini', 'arobaini',
    'hamsini', 'sitini', 'sabini', 'themanini', 'tisini'
  ];

  static String _number(String s) {
    if (s.length > 6) return s.split('').map((d) => _ones[int.parse(d)]).join(' ');
    return _words(int.parse(s));
  }

  static String _words(int n) {
    if (n < 10) return _ones[n];
    String rest(int r) => r == 0 ? '' : ' na ${_words(r)}';
    if (n < 100) return '${_tens[n ~/ 10]}${rest(n % 10)}';
    if (n < 1000) return 'mia ${_ones[n ~/ 100]}${rest(n % 100)}';
    return 'elfu ${_words(n ~/ 1000)}${rest(n % 1000)}';
  }
}

void _worker(List<Object> args) {
  final main = args[0] as SendPort;
  final dir = args[1] as String;
  late final so.OfflineTts tts;
  try {
    so.initBindings();
    tts = so.OfflineTts(so.OfflineTtsConfig(
        model: so.OfflineTtsModelConfig(
            vits: so.OfflineTtsVitsModelConfig(
                model: '$dir/model.onnx', tokens: '$dir/tokens.txt'),
            numThreads: 2)));
  } catch (_) {
    main.send(null);
    return;
  }
  final port = ReceivePort();
  main.send(port.sendPort);
  port.listen((msg) {
    final m = msg as List<Object>;
    final reply = m[2] as SendPort;
    try {
      final a = tts.generate(text: m[0] as String, sid: 0, speed: 1.0);
      reply.send(so.writeWave(
          filename: m[1] as String,
          samples: a.samples,
          sampleRate: a.sampleRate));
    } catch (_) {
      reply.send(false);
    }
  });
}
