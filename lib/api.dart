import 'dart:convert';
import 'package:path_provider/path_provider.dart';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

String baseUrl = 'https://zingapp.alwaysdata.net';
const String _configUrl =
    'https://raw.githubusercontent.com/hamisisalehe10-debug/zing-config/main/config.json';

Future<void> loadConfig() async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString('server_url');
  if (saved != null && saved.startsWith('https://')) baseUrl = saved;
  try {
    final r = await http
        .get(Uri.parse(_configUrl))
        .timeout(const Duration(seconds: 4));
    if (r.statusCode == 200) {
      final v = (jsonDecode(r.body)['server'] ?? '').toString().trim();
      final s = v.replaceAll(RegExp(r'/+$'), '');
      if (s.startsWith('https://')) {
        baseUrl = s;
        await prefs.setString('server_url', s);
      }
    }
  } catch (_) {}
}

class Subject {
  final String key, name, icon;
  final bool ready, on;
  Subject(this.key, this.name, this.icon, this.ready, this.on);
}

List<Subject> parseSubjects(Map<String, dynamic> d) {
  final l = d['subjects'];
  if (l is! List) return [];
  return l.map((e) {
    final m = Map<String, dynamic>.from(e as Map);
    return Subject(m['key'].toString(), m['name'].toString(),
        (m['icon'] ?? '').toString(), m['ready'] == true, m['on'] == true);
  }).toList();
}

class Api {
  static Map<String, String> _cookies = {};
  static String _csrf = '';
  static String lastErr = '';

  static Map<String, String> get imgHeaders => _headers();

  static Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('cookies');
    if (raw != null) {
      try {
        _cookies = Map<String, String>.from(jsonDecode(raw) as Map);
      } catch (_) {}
    }
  }

  static Future<void> _store(http.Response r) async {
    final sc = r.headers['set-cookie'];
    if (sc == null) return;
    final re = RegExp(r'(?:^|,\s*)([^=;,\s]+)=([^;]*)');
    for (final m in re.allMatches(sc)) {
      final k = m.group(1)!;
      final v = m.group(2)!;
      if (v.isEmpty || v == 'deleted') {
        _cookies.remove(k);
      } else {
        _cookies[k] = v;
      }
    }
    final p = await SharedPreferences.getInstance();
    await p.setString('cookies', jsonEncode(_cookies));
  }

  static Map<String, String> _headers({bool post = false}) {
    final h = <String, String>{'Accept': 'application/json'};
    if (_cookies.isNotEmpty) {
      h['Cookie'] =
          _cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');
    }
    if (post) {
      h['Content-Type'] = 'application/json';
      h['X-CSRF'] = _csrf;
    }
    return h;
  }

  static Map<String, dynamic> _parse(http.Response r) {
    try {
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      if (d is Map) return Map<String, dynamic>.from(d);
    } catch (_) {}
    return {'error': 'Unexpected server response (${r.statusCode}).'};
  }

  static Map<String, dynamic> _net() =>
      {'error': 'Network error. Check your connection.'};

  static Future<File> _cf(String path) async {
    final d = await getApplicationSupportDirectory();
    final dir = Directory('${d.path}/apicache');
    if (!await dir.exists()) await dir.create(recursive: true);
    var a = 2166136261, b = 5381;
    for (final c in path.codeUnits) {
      a = ((a ^ c) * 16777619) & 0xFFFFFFFF;
      b = ((b * 33) + c) & 0xFFFFFFFF;
    }
    return File('${dir.path}/${a.toRadixString(16)}${b.toRadixString(16)}.json');
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final skip = path.contains('a=csrf');
    try {
      final r = await http
          .get(Uri.parse(baseUrl + path), headers: _headers())
          .timeout(const Duration(seconds: 15));
      await _store(r);
      final d = _parse(r);
      if (!skip && r.statusCode == 200 && d['error'] == null) {
        try {
          await (await _cf(path)).writeAsBytes(r.bodyBytes);
        } catch (_) {}
      }
      return d;
    } catch (e) {
      lastErr = e.toString();
      if (!skip) {
        try {
          final f = await _cf(path);
          if (await f.exists()) {
            final d = jsonDecode(utf8.decode(await f.readAsBytes()));
            if (d is Map) return Map<String, dynamic>.from(d);
          }
        } catch (_) {}
      }
      return _net();
    }
  }


  static Future<void> _ensureCsrf({bool force = false}) async {
    if (_csrf.isNotEmpty && !force) return;
    final d = await get('/api/app.php?a=csrf');
    _csrf = (d['csrf'] ?? '').toString();
  }

  static Future<Map<String, dynamic>> post(
      String path, Map<String, dynamic> body, {int secs = 15}) async {
    try {
      await _ensureCsrf();
      var r = await http
          .post(Uri.parse(baseUrl + path),
              headers: _headers(post: true), body: jsonEncode(body))
          .timeout(Duration(seconds: secs));
      await _store(r);
      if (r.statusCode == 403) {
        await _ensureCsrf(force: true);
        r = await http
            .post(Uri.parse(baseUrl + path),
                headers: _headers(post: true), body: jsonEncode(body))
            .timeout(Duration(seconds: secs));
        await _store(r);
      }
      return _parse(r);
    } catch (e) {
      lastErr = e.toString();
      return _net();
    }
  }
}
