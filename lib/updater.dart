import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';
import 'lang.dart';

const _mime = 'application/vnd.android.package-archive';

class Updater {
  static bool _shown = false;

  // A finished download waits here; it installs the next time Zing starts.
  static Future<bool> _pending(int mine) async {
    final p = await SharedPreferences.getInstance();
    final code = p.getInt('pend_code') ?? 0;
    final path = p.getString('pend_path') ?? '';
    if (code == 0) return false;
    if (code <= mine || path.isEmpty || !File(path).existsSync()) {
      await p.remove('pend_code');
      await p.remove('pend_path');
      try {
        if (path.isNotEmpty) File(path).deleteSync();
      } catch (_) {}
      return false;
    }
    await OpenFilex.open(path, type: _mime);
    return true;
  }

  static Future<void> _checkWin(BuildContext context, {bool manual = false}) async {
    if (_shown && !manual) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final mine = int.tryParse(info.buildNumber) ?? 0;
      final c = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final rq = await c.getUrl(Uri.parse('https://api.github.com/repos/hamisisalehe10-debug/zing_app/releases/tags/windows-latest'));
      rq.headers.set('User-Agent', 'HaSwa-Windows');
      final rs = await rq.close();
      final body = await rs.transform(utf8.decoder).join();
      c.close();
      final m = RegExp(r'build=(\d+)').firstMatch(body);
      final code = int.tryParse(m?.group(1) ?? '') ?? 0;
      if (!context.mounted) return;
      if (rs.statusCode != 200 || code <= mine) {
        if (manual) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(tr('You have the latest version', 'Tayari una toleo jipya zaidi'))));
        }
        return;
      }
      _shown = true;
      showDialog(
          context: context,
          builder: (_) => AlertDialog(
                title: Text(tr('Update available', 'Toleo jipya lipo')),
                content: Text(tr(
                    'A new Windows version is ready. Download it, extract it and run zing_app.exe.',
                    'Toleo jipya la Windows lipo. Lipakue, lifungue (Extract) na uendeshe zing_app.exe.')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Later', 'Baadaye'))),
                  TextButton(
                      onPressed: () {
                        launchUrl(Uri.parse('https://github.com/hamisisalehe10-debug/zing_app/releases/download/windows-latest/HaSwa-windows.zip'),
                            mode: LaunchMode.externalApplication);
                        Navigator.pop(context);
                      },
                      child: Text(tr('Download', 'Pakua'))),
                ],
              ));
    } catch (_) {}
  }

  static Future<void> check(BuildContext context, {bool manual = false}) async {
    if (const String.fromEnvironment('STORE') == 'play') return;
    if (Platform.isWindows) return _checkWin(context, manual: manual);
    if (_shown && !manual) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final mine = int.tryParse(info.buildNumber) ?? 0;
      if (!manual && await _pending(mine)) {
        _shown = true;
        return;
      }
      final d = await Api.get('/api/version.php');
      if (!context.mounted) return;
      final code = (d['code'] is num) ? (d['code'] as num).toInt() : 0;
      if (d['ok'] != true || code <= mine) {
        if (manual) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(tr('You have the latest version',
                  'Tayari una toleo jipya zaidi'))));
        }
        return;
      }
      _shown = true;
      final force = d['force'] == true;
      showDialog(
          context: context,
          barrierDismissible: !force,
          builder: (_) => _UpdDialog(d));
    } catch (_) {}
  }
}

class _UpdDialog extends StatefulWidget {
  final Map<String, dynamic> d;
  const _UpdDialog(this.d);
  @override
  State<_UpdDialog> createState() => _UpdState();
}

class _UpdState extends State<_UpdDialog> {
  double? p;
  String? err;
  String? path;
  bool busy = false, done = false;
  bool get force => widget.d['force'] == true;

  Future<void> _install() async {
    final r = await OpenFilex.open(path!, type: _mime);
    if (r.type == ResultType.permissionDenied) throw 'perm';
    if (r.type != ResultType.done) throw r.message;
  }

  Future<void> _go() async {
    setState(() {
      busy = true;
      err = null;
      p = 0;
    });
    try {
      final code = (widget.d['code'] as num).toInt();
      final pr = await SharedPreferences.getInstance();
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/zing-update-$code.apk');
      path = f.path;
      if (!(pr.getInt('pend_code') == code && f.existsSync())) {
        final c = HttpClient();
        final req = await c.getUrl(Uri.parse(widget.d['url'].toString()));
        final res = await req.close();
        if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
        final total = res.contentLength;
        if (total <= 0 && mounted) setState(() => p = null);
        final sink = f.openWrite();
        int got = 0;
        await for (final chunk in res) {
          sink.add(chunk);
          got += chunk.length;
          if (total > 0 && mounted) setState(() => p = got / total);
        }
        await sink.close();
        c.close();
        await pr.setInt('pend_code', code);
        await pr.setString('pend_path', f.path);
      }
      if (force) {
        await _install();
        if (mounted) setState(() => busy = false);
      } else if (mounted) {
        setState(() {
          busy = false;
          done = true;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        err = e == 'perm'
            ? tr('Allow installs from this app in the settings screen that opened, then tap Update again.',
                'Ruhusu programu hii kusakinisha kwenye mipangilio iliyofunguka, kisha bonyeza Sasisha tena.')
            : tr('Download failed. Check your internet and try again.',
                'Imeshindwa kupakua. Angalia intaneti ujaribu tena.');
      });
    }
  }

  Future<void> _now() async {
    try {
      await _install();
    } catch (_) {
      if (mounted) {
        setState(() => err = tr('Could not open the installer.', 'Imeshindwa kufungua kisakinishi.'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final notes = (widget.d['notes'] ?? '').toString();
    final name = (widget.d['name'] ?? '').toString();
    return PopScope(
      canPop: !force && !busy,
      child: AlertDialog(
        title: Text(tr('Update available', 'Toleo jipya lipo')),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (name.isNotEmpty) Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
          if (notes.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(notes)),
          if (force && !busy && !done)
            Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(tr('This update is required to keep using the app.', 'Sasisho hili ni la lazima ili uendelee kutumia programu.'),
                    style: const TextStyle(fontWeight: FontWeight.w700))),
          if (busy) ...[
            const SizedBox(height: 16),
            LinearProgressIndicator(value: p),
            if (p != null)
              Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Center(child: Text('${(p! * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800)))),
          ],
          if (done)
            Padding(
                padding: const EdgeInsets.only(top: 14),
                child: Text(tr('Download complete. The update will install when you restart the app.',
                    'Imepakuliwa. Sasisho litasakinishwa ukifungua programu upya.'))),
          if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(err!, style: const TextStyle(color: Colors.red))),
        ]),
        actions: [
          if (done) ...[
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
            TextButton(onPressed: _now, child: Text(tr('Install now', 'Sakinisha sasa'))),
          ] else ...[
            if (!force && !busy)
              TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Later', 'Baadaye'))),
            TextButton(onPressed: busy ? null : _go, child: Text(tr('Update', 'Sasisha'))),
          ],
        ],
      ),
    );
  }
}
