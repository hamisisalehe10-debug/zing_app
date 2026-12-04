import 'stats.dart';
import 'package:flutter/material.dart';
import 'api.dart';
import 'avatar.dart';
import 'social.dart';

class UserScreen extends StatefulWidget {
  final int uid;
  const UserScreen({super.key, required this.uid});
  @override
  State<UserScreen> createState() => _UserState();
}

class _UserState extends State<UserScreen> {
  Map<String, dynamic>? u;
  List<Map<String, dynamic>> posts = [];
  Map<String, String> av = {};
  bool loading = true, busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { loading = true; err = ''; });
    final d = await Api.get('/api/feed.php?a=user&id=${widget.uid}');
    if (!mounted) return;
    if (d['user'] is! Map) {
      setState(() { loading = false; err = (d['error'] ?? 'Could not load this profile.').toString(); });
      return;
    }
    setState(() {
      loading = false;
      u = Map<String, dynamic>.from(d['user'] as Map);
      posts = (d['posts'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      av = avMap(d['av']);
    });
  }

  Future<void> _follow() async {
    if (busy || u == null) return;
    setState(() => busy = true);
    final d = await Api.post('/api/feed.php?a=follow', {'id': widget.uid});
    if (!mounted) return;
    setState(() {
      busy = false;
      if (d['error'] == null) {
        u!['fol'] = d['following'] == true;
        u!['followers'] = d['followers'];
      }
    });
    if (d['error'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(d['error'].toString())));
    }
  }

  Widget _count(dynamic n, String t) => Column(children: [
        Text('${n ?? 0}', style: zf(24, w: FontWeight.w900)),
        Text(t, style: zf(14, c: zMute)),
      ]);

  Widget _tile(BuildContext context, IconData ic, Color c, String big, String small) {
    final w = (MediaQuery.of(context).size.width - 52) / 2;
    return Container(
      width: w,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(border: Border.all(color: zLine, width: 2), borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Icon(ic, color: c, size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(big, style: zf(20, w: FontWeight.w900)),
            Text(small, style: zf(13, c: zMute)),
          ]),
        ),
      ]),
    );
  }

  Widget _post(Map<String, dynamic> p) {
    final lesson = (p['lesson'] ?? '').toString();
    final body = (p['body'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(border: Border.all(color: zLine, width: 2), borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (body.isNotEmpty) Text(body, style: zf(16, w: FontWeight.w600)),
        if (lesson.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFE6FBF5), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(Icons.menu_book_rounded, color: ZTheme.accent.value, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(lesson, style: zf(14, w: FontWeight.w800))),
              starsRow((p['stars'] as num).toInt(), 18),
            ]),
          ),
        const SizedBox(height: 8),
        Text('${p['likes']} likes  \u00b7  ${p['comments']} comments  \u00b7  ${ago((p['ts'] as num).toInt())}',
            style: zf(13, c: zMute)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (u == null) {
      body = Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(err, style: zf(16)),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _load, child: const Text('Retry')),
        ]),
      );
    } else {
      final x = u!;
      final who = x['who'].toString();
      final flag = flagOf((x['cc'] ?? '').toString());
      final fol = x['fol'] == true;
      body = ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 30), children: [
        Center(child: ZAvatar(uid: widget.uid, pv: (x['pv'] as num?)?.toInt() ?? 0, svg: av[who] ?? '', size: 130)),
        const SizedBox(height: 14),
        Center(child: Text(x['name'].toString() + (flag.isEmpty ? '' : '  ' + flag), style: zf(26, w: FontWeight.w900))),
        Center(child: Text('JOINED ${x['joined']}', style: zf(13, w: FontWeight.w800, c: const Color(0xFF999999)))),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          _count(x['following'], 'Following'),
          const SizedBox(width: 40),
          _count(x['followers'], 'Followers'),
        ]),
        if (x['me'] != true) ...[
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: busy ? null : _follow,
              style: ElevatedButton.styleFrom(
                backgroundColor: fol ? Colors.white : ZTheme.accent.value,
                foregroundColor: fol ? ZTheme.accent.value : Colors.white,
                elevation: 0,
                side: BorderSide(color: ZTheme.accent.value, width: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(fol ? 'FOLLOWING' : 'FOLLOW', style: zf(15, w: FontWeight.w900, c: fol ? ZTheme.accent.value : Colors.white)),
            ),
          ),
        ],
        const SizedBox(height: 20),
        Wrap(spacing: 12, runSpacing: 12, children: [
          _tile(context, Icons.local_fire_department, const Color(0xFFFF9600), '${x['streak']} days', 'Day streak'),
          _tile(context, Icons.bolt, const Color(0xFFFFC800), '${x['xp']}', 'Total XP'),
          _tile(context, Icons.check_circle, const Color(0xFF58CC02), '${x['lessons']}', 'Lessons done'),
          _tile(context, Icons.star_rounded, const Color(0xFFFFC800), '${x['stars']}', 'Stars'),
        ]),
        const SizedBox(height: 22),
        Text('Posts', style: zf(20, w: FontWeight.w900)),
        const SizedBox(height: 10),
        if (posts.isEmpty) Text('No posts yet.', style: zf(15, c: zMute)),
        for (final p in posts) _post(p),
      ]);
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded)),
          ),
          Expanded(child: body),
        ]),
      ),
    );
  }
}
