import 'dart:convert';
import 'dart:io';

class ZaCfg {
  static Map<String, dynamic> d = {};
  static bool _done = false;

  static Future<void> load() async {
    if (_done) return;
    try {
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final v = DateTime.now().millisecondsSinceEpoch ~/ 60000;
      final rq = await c.getUrl(Uri.parse(
          'https://zingapp.alwaysdata.net/ai_config.json?v=$v'));
      final rs = await rq.close().timeout(const Duration(seconds: 5));
      if (rs.statusCode == 200) {
        final j = jsonDecode(await rs.transform(utf8.decoder).join());
        if (j is Map<String, dynamic>) {
          d = j;
          _done = true;
        }
      }
      c.close();
    } catch (_) {}
  }

  static String s(String k, String def) {
    final v = d[k];
    return (v is String && v.isNotEmpty) ? v : def;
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
