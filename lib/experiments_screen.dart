import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'lab_screen.dart';

const String _expBase = 'https://zingapp.alwaysdata.net';
const List<String> _expOrder = ['Physics', 'Chemistry', 'Biology'];

Color _expColor(dynamic h) {
  try {
    final s = h.toString().replaceAll('#', '');
    return Color(int.parse('FF$s', radix: 16));
  } catch (_) {
    return const Color(0xFF0B78D0);
  }
}

/// Experiments home: subjects as headings, lab cards scroll sideways.
class ExperimentsScreen extends StatefulWidget {
  const ExperimentsScreen({super.key});
  @override
  State<ExperimentsScreen> createState() => _ExperimentsState();
}

class _ExperimentsState extends State<ExperimentsScreen> {
  Map<String, List<Map<String, dynamic>>> _groups = {};
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final c = HttpClient();
      final rq = await c.getUrl(Uri.parse(
          '$_expBase/labs_registry.json?x=${DateTime.now().millisecondsSinceEpoch}'));
      final rs = await rq.close();
      final body = await rs.transform(utf8.decoder).join();
      c.close();
      final j = jsonDecode(body) as Map<String, dynamic>;
      final g = <String, List<Map<String, dynamic>>>{};
      for (final l in (j['labs'] as List)) {
        final m = Map<String, dynamic>.from(l as Map);
        if (m['status'] != 'ready') continue;
        final s = (m['subject'] ?? 'Physics').toString();
        g.putIfAbsent(s, () => []).add(m);
      }
      if (!mounted) return;
      setState(() {
        _groups = g;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _err = 'Could not load experiments. Check your connection.';
        _loading = false;
      });
    }
  }

  void _open(Map<String, dynamic> m) {
    final u = (m['url'] ?? '').toString();
    final full = u.startsWith('http') ? u : '$_expBase$u';
    Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => LabScreen(url: full)));
  }

  List<String> get _subjects {
    final k = _groups.keys.toList();
    k.sort((a, b) {
      final ia = _expOrder.indexOf(a), ib = _expOrder.indexOf(b);
      return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
    });
    return k;
  }

  Widget _card(Map<String, dynamic> m) {
    final col = _expColor(m['color']);
    final title = (m['title'] ?? '').toString().replaceFirst(RegExp(r'^Open\s+'), '');
    final desc = (m['desc'] ?? '').toString();
    return GestureDetector(
      onTap: () => _open(m),
      child: Container(
        width: 270,
        margin: const EdgeInsets.only(right: 14, bottom: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 3))
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [col, Color.lerp(col, Colors.black, 0.35)!]),
            ),
            child: const Center(
                child: Icon(Icons.view_in_ar_rounded, color: Colors.white, size: 56)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              if (desc.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: Colors.black54)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBFCFE),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6CB4E8),
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text('Experiments',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _err != null
              ? Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_err!),
                  const SizedBox(height: 10),
                  ElevatedButton(onPressed: _load, child: const Text('Retry')),
                ]))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 0, 24),
                  children: [
                    for (final s in _subjects) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12, top: 4),
                        child: Text(s,
                            style: const TextStyle(
                                fontSize: 28, fontWeight: FontWeight.w800)),
                      ),
                      SizedBox(
                        height: 262,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [for (final m in _groups[s]!) _card(m)],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
    );
  }
}
