import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class ZCache {
  static const offHtml =
      '<meta name="viewport" content="width=device-width,initial-scale=1">'
      '<body style="font-family:sans-serif;text-align:center;padding:60px 24px">'
      '<h2>Hakuna mtandao</h2><p>Somo hili bado halijahifadhiwa. '
      'Washa mtandao kisha jaribu tena.</p>'
      '<button onclick="N.postMessage(\'retry\')" style="font-size:18px;'
      'padding:12px 32px;border:0;border-radius:14px;background:#56ADE8;'
      'color:#fff">Jaribu tena</button></body>';

  static Future<File> _f(String k) async {
    final d = await getApplicationSupportDirectory();
    var h = 0x811c9dc5;
    for (final c in k.codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xFFFFFFFF;
    }
    return File('${d.path}/zc_${h.toRadixString(16)}.txt');
  }

  static Future<void> put(String k, String v) async {
    try {
      await (await _f(k)).writeAsString(v);
    } catch (_) {}
  }

  static Future<String?> get(String k) async {
    try {
      final f = await _f(k);
      if (await f.exists()) return await f.readAsString();
    } catch (_) {}
    return null;
  }

  static Future<void> saveHtml(String url, String key) async {
    try {
      final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      final t = utf8.decode(r.bodyBytes, allowMalformed: true);
      if (r.statusCode == 200 && t.length > 200) await put(key, t);
    } catch (_) {}
  }
}
