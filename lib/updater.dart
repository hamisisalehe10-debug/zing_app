import 'dart:io';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'api.dart';
import 'lang.dart';

class Updater {
  static bool _shown = false;

  static Future<void> check(BuildContext context, {bool manual = false}) async {
    if (_shown && !manual) return;
    try {
      final info = await PackageInfo.fromPlatform();
      final mine = int.tryParse(info.buildNumber) ?? 0;
      final d = await Api.get('/api/version.php');
      if (!context.mounted) return;
      final code = (d['code'] is num) ? (d['code'] as num).toInt() : 0;
      if (d['ok'] != true || code <= mine) {
        if (manual) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(tr('You have the latest version',
                  'Una toleo jipya zaidi tayari'))));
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
  bool busy = false;
  bool get force => widget.d['force'] == true;

  Future<void> _go() async {
    setState(() {
      busy = true;
      err = null;
      p = 0;
    });
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/zing-update.apk');
      final c = HttpClient();
      final req = await c.getUrl(Uri.parse(widget.d['url'].toString()));
      final res = await req.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final total = res.contentLength;
      final sink = f.openWrite();
      int got = 0;
      await for (final chunk in res) {
        sink.add(chunk);
        got += chunk.length;
        if (total > 0 && mounted) setState(() => p = got / total);
      }
      await sink.close();
      c.close();
      final r = await OpenFilex.open(f.path,
          type: 'application/vnd.android.package-archive');
      if (r.type == ResultType.permissionDenied) {
        throw 'perm';
      } else if (r.type != ResultType.done) {
        throw r.message;
      }
      if (mounted) setState(() => busy = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        busy = false;
        err = e == 'perm'
            ? tr('Allow installs from Zing in the settings screen that opened, then tap Update again.',
                'Ruhusu Zing kusakinisha kwenye mipangilio iliyofunguka, kisha bonyeza Sasisha tena.')
            : tr('Download failed. Check your internet and try again.',
                'Imeshindwa kupakua. Angalia intaneti ujaribu tena.');
      });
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
          if (busy) Padding(padding: const EdgeInsets.only(top: 16), child: LinearProgressIndicator(value: p)),
          if (err != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(err!, style: const TextStyle(color: Colors.red))),
        ]),
        actions: [
          if (!force && !busy)
            TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Later', 'Baadaye'))),
          TextButton(onPressed: busy ? null : _go, child: Text(tr('Update', 'Sasisha'))),
        ],
      ),
    );
  }
}
