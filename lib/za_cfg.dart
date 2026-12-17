import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'lang.dart';
import 'stats.dart';

/// AI settings read from the server (ai_config.json). Edit that file to change
/// texts or switch features, without a new APK.
class ZaCfg {
  static Map<String, dynamic> d = {};
  static final ValueNotifier<int> rev = ValueNotifier<int>(0);
  static DateTime? _at;
  static String _raw = '';

  static Future<void> load() async {
    final now = DateTime.now();
    if (_at != null && now.difference(_at!).inSeconds < 55) return;
    _at = now;
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final v = now.millisecondsSinceEpoch ~/ 60000;
      final rq = await c.getUrl(
          Uri.parse('https://zingapp.alwaysdata.net/ai_config.json?v=$v'));
      final rs = await rq.close().timeout(const Duration(seconds: 5));
      if (rs.statusCode == 200) {
        final body = await rs.transform(utf8.decoder).join();
        final j = jsonDecode(body);
        if (j is Map<String, dynamic> && body != _raw) {
          _raw = body;
          d = j;
          rev.value++;
        }
      }
    } catch (_) {
      _at = null;
    } finally {
      c.close();
    }
  }

  static String s(String k, String def) {
    final v = d[k];
    return (v is String && v.isNotEmpty) ? v : def;
  }

  /// A feature is on unless the server says false.
  static bool on(String k) => d[k] != false;

  /// Server text {"en": "...", "sw": "..."}, else the built-in text.
  static String t(String k, String en, String sw) {
    final v = d[k];
    if (v is Map) {
      final x = v[tr('en', 'sw')];
      if (x is String && x.isNotEmpty) return x;
    }
    return tr(en, sw);
  }

  static List<Map<String, String>> chips() {
    final v = d['chips'];
    final out = <Map<String, String>>[];
    if (v is List) {
      for (final x in v) {
        if (x is Map && x['en'] is String && x['sw'] is String) {
          out.add({'en': x['en'] as String, 'sw': x['sw'] as String});
        }
      }
    }
    if (out.isNotEmpty) return out.take(5).toList();
    return [
      {'en': 'Explain photosynthesis simply', 'sw': 'Nieleze usanisinuru kwa urahisi'},
      {'en': 'Give me 5 practice questions', 'sw': 'Nipe maswali 5 ya mazoezi'},
      {'en': 'Help me solve a maths problem', 'sw': 'Nisaidie kutatua swali la hesabu'},
    ];
  }
}
