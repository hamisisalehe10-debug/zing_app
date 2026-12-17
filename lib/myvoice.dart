import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

import 'api.dart';
import 'za_cfg.dart';

/// HaSwa's own voices (Kiswahili 'sw' and English 'en') made on the phone.
/// The models are downloaded once, in the background, in pieces that can resume.
/// Until a voice is ready, Live uses the server voice or the phone voice instead.
class MyVoice {
  /// -1 = nothing happening, 0..99 = downloading, 100 = all voices ready
  static final ValueNotifier<int> pct = ValueNotifier<int>(-1);

  static const List<String> _langs = ['sw', 'en'];
  static bool _started = false;
  static bool _dataOk = false;
  static Future<bool> Function(int bytes)? askData;
  static String _root = '';
  static Future<void>? _scanned;
  static final Map<String, String> _ready = {};
  static final Map<String, Future<SendPort?>> _workers = {};
  static int _n = 0;

  // ------------------------------------------------------------ local files
  static Future<void> _scan() => _scanned ??= _doScan();

  static Future<void> _doScan() async {
    try {
      _root = (await getApplicationSupportDirectory()).path;
    _dataOk = File('$_root/.data_ok').existsSync();
      for (final l in _langs) {
        String? best;
        DateTime? bestAt;
        for (final e in Directory(_root).listSync()) {
          final p = e.path;
          final base = p.split('/').last;
          if (e is Directory &&
              base.startsWith('haswa_voice_${l}_') &&
              File('$p/.done').existsSync()) {
            final at = File('$p/.done').lastModifiedSync();
            if (bestAt == null || at.isAfter(bestAt)) {
              best = p;
              bestAt = at;
            }
          }
        }
        if (best != null) _ready[l] = best;
      }
    } catch (_) {}
  }

  // -------------------------------------------------------------- download
  static Future<bool> _onWifi() async {
    try {
      final r = await Connectivity().checkConnectivity();
      return r.contains(ConnectivityResult.wifi) ||
          r.contains(ConnectivityResult.ethernet);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _netOk() async {
    try {
      if (await _onWifi()) return true;
      if (ZaCfg.on('voice.wifi_only')) return false;
      final r = await Connectivity().checkConnectivity();
      return r.any((x) => x != ConnectivityResult.none);
    } catch (_) {
      return false;
    }
  }

  // ignore: unused_element
  static Future<bool> _netOkOld() async {
    if (!ZaCfg.on('voice.wifi_only')) return true;
    try {
      final r = await Connectivity().checkConnectivity();
      return r.contains(ConnectivityResult.wifi) ||
          r.contains(ConnectivityResult.ethernet);
    } catch (_) {
      return false;
    }
  }

  /// Call when the AI page opens. Safe to call many times.
  static Future<void> start() async {
    if (_started || !ZaCfg.on('voice.own')) return;
    _started = true;
    await _scan();
    for (var tries = 0; tries < 5; tries++) {
      if (!await _netOk()) break;
      try {
        if (await _sync()) return;
      } catch (_) {}
      await Future<void>.delayed(Duration(seconds: 15 * (tries + 1)));
    }
    _started = false; // try again next time the page opens
  }

  static Future<bool> _sync() async {
    final d = await Api.get('/api/voicefile.php?a=info');
    final voices = d['voices'];
    if (d['ok'] != true || voices is! Map) return false;

    // what is still missing
    final jobs = <List<Object>>[]; // [lang, version, name, size]
    var total = 0;
    for (final l in _langs) {
      final m = voices[l];
      if (m is! Map) continue;
      final v = (m['v'] ?? '').toString();
      final files = m['files'];
      if (v.isEmpty || files is! List) continue;
      final dir = '$_root/haswa_voice_${l}_$v';
      if (File('$dir/.done').existsSync()) {
        _ready[l] = dir;
        continue;
      }
      for (final f in files) {
        if (f is! Map) continue;
        final size = int.tryParse((f['size'] ?? '').toString()) ?? 0;
        jobs.add([l, v, (f['n'] ?? '').toString(), size]);
        total += size;
      }
    }
    if (jobs.isEmpty) {
      pct.value = 100;
      return true;
    }

    if (!_dataOk && !await _onWifi()) {
      final ask = askData;
      if (ask == null) return false;
      final ok = await ask(total);
      if (!ok) return true;
      _dataOk = true;
      try {
        File('$_root/.data_ok').writeAsStringSync('1');
      } catch (_) {}
    }
    var finished = 0;
    pct.value = 0;
    final client = http.Client();
    try {
      for (final j in jobs) {
        final l = j[0] as String;
        final v = j[1] as String;
        final name = j[2] as String;
        final size = j[3] as int;
        final dir = '$_root/haswa_voice_${l}_$v';
        await Directory(dir).create(recursive: true);
        final done = File('$dir/$name');
        if (!(done.existsSync() && done.lengthSync() == size)) {
          await _fetchFile(client, l, name, size, dir, (got) {
            final p = total == 0 ? 0 : (100 * (finished + got) / total).floor();
            if (p != pct.value && p < 100) pct.value = p;
          });
        }
        finished += size;
        // last file of this language finished?
        final last = jobs.lastIndexWhere((x) => x[0] == l && x[1] == v);
        if (identical(j, jobs[last])) {
          await File('$dir/.done').writeAsString(v);
          _ready[l] = dir;
          _workers.remove(l);
          for (final e in Directory(_root).listSync()) {
            if (e is Directory &&
                e.path != dir &&
                e.path.split('/').last.startsWith('haswa_voice_${l}_')) {
              try {
                e.deleteSync(recursive: true);
              } catch (_) {}
            }
          }
        }
      }
    } finally {
      client.close();
    }
    pct.value = 100;
    return true;
  }

  static Future<void> _fetchFile(http.Client client, String l, String name,
      int size, String dir, void Function(int) onGot) async {
    final part = File('$dir/$name.part');
    var have = part.existsSync() ? part.lengthSync() : 0;
    if (have > size) {
      part.deleteSync();
      have = 0;
    }
    if (have < size) {
      final req = http.Request(
          'GET', Uri.parse('$baseUrl/api/voicefile.php?l=$l&f=$name'));
      req.headers.addAll(Api.imgHeaders);
      req.headers['Accept'] = '*/*';
      if (have > 0) req.headers['Range'] = 'bytes=$have-';
      final res = await client.send(req).timeout(const Duration(seconds: 30));
      if (res.statusCode != 200 && res.statusCode != 206) {
        throw Exception('HTTP ${res.statusCode}');
      }
      final append = res.statusCode == 206 && have > 0;
      if (!append) have = 0;
      final sink = part.openWrite(mode: append ? FileMode.append : FileMode.write);
      try {
        await for (final chunk in res.stream) {
          sink.add(chunk);
          have += chunk.length;
          onGot(have);
        }
      } finally {
        await sink.close();
      }
    }
    if (part.lengthSync() != size) throw Exception('incomplete');
    await part.rename('$dir/$name');
  }

  // ------------------------------------------------------------- speaking
  static Future<SendPort?> _worker(String l) {
    if (_ready[l] == null) return Future<SendPort?>.value(null);
    return _workers[l] ??= _spawn(l);
  }

  static Future<SendPort?> _spawn(String l) async {
    try {
      final rx = ReceivePort();
      await Isolate.spawn(_run, <Object>[rx.sendPort, _ready[l]!]);
      final first = await rx.first.timeout(const Duration(seconds: 60));
      if (first is SendPort) return first;
    } catch (_) {}
    _workers.remove(l);
    return null;
  }

  /// WAV bytes, or null when this voice is not ready (then the caller uses
  /// another voice).
  static Future<Uint8List?> synth(String text, String lang) async {
    if (!ZaCfg.on('voice.own')) return null;
    await _scan();
    final l = lang == 'sw' ? 'sw' : 'en';
    final port = await _worker(l);
    if (port == null) return null;
    try {
      final path = '${_ready[l]}/say_${_n++}.wav';
      final reply = ReceivePort();
      port.send(<Object>[_clean(text, l), path, reply.sendPort]);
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

  static String _clean(String t, String l) => t
      .toLowerCase()
      .replaceAll(RegExp(r'[*_#`$\\]'), ' ')
      .replaceAllMapped(RegExp(r'\d+'),
          (m) => ' ${l == 'sw' ? _numSw(m[0]!) : _numEn(m[0]!)} ');

  static const _swOnes = [
    'sifuri', 'moja', 'mbili', 'tatu', 'nne', 'tano', 'sita', 'saba', 'nane', 'tisa'
  ];
  static const _swTens = [
    '', 'kumi', 'ishirini', 'thelathini', 'arobaini', 'hamsini', 'sitini',
    'sabini', 'themanini', 'tisini'
  ];

  static String _numSw(String s) {
    if (s.length > 6) return s.split('').map((d) => _swOnes[int.parse(d)]).join(' ');
    return _wSw(int.parse(s));
  }

  static String _wSw(int n) {
    if (n < 10) return _swOnes[n];
    String rest(int r) => r == 0 ? '' : ' na ${_wSw(r)}';
    if (n < 100) return '${_swTens[n ~/ 10]}${rest(n % 10)}';
    if (n < 1000) return 'mia ${_swOnes[n ~/ 100]}${rest(n % 100)}';
    return 'elfu ${_wSw(n ~/ 1000)}${rest(n % 1000)}';
  }

  static const _enOnes = [
    'zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight',
    'nine', 'ten', 'eleven', 'twelve', 'thirteen', 'fourteen', 'fifteen',
    'sixteen', 'seventeen', 'eighteen', 'nineteen'
  ];
  static const _enTens = [
    '', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety'
  ];

  static String _numEn(String s) {
    if (s.length > 6) return s.split('').map((d) => _enOnes[int.parse(d)]).join(' ');
    return _wEn(int.parse(s));
  }

  static String _wEn(int n) {
    if (n < 20) return _enOnes[n];
    if (n < 100) {
      return _enTens[n ~/ 10] + (n % 10 == 0 ? '' : ' ${_enOnes[n % 10]}');
    }
    if (n < 1000) {
      return '${_enOnes[n ~/ 100]} hundred${n % 100 == 0 ? '' : ' and ${_wEn(n % 100)}'}';
    }
    return '${_wEn(n ~/ 1000)} thousand${n % 1000 == 0 ? '' : ' ${_wEn(n % 1000)}'}';
  }
}

void _run(List<Object> args) {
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
