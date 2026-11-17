import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'avatar.dart';
import 'bottombar.dart';

const _teal = Color(0xFF08C49A);
const _line = Color(0xFFE5E5E5);
const _mute = Color(0xFF777777);

TextStyle _f(double s, {FontWeight w = FontWeight.w700, Color c = const Color(0xFF3C3C3C)}) =>
    GoogleFonts.nunito(fontSize: s, fontWeight: w, color: c);

String _ago(int ts) {
  final d = DateTime.now().millisecondsSinceEpoch ~/ 1000 - ts;
  if (d < 60) return 'now';
  if (d < 3600) return '${d ~/ 60}m';
  if (d < 86400) return '${d ~/ 3600}h';
  return '${d ~/ 86400}d';
}

Widget _avatar(String svg, double size) => Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFDDF4FF)),
      child: ClipOval(
        child: svg.isEmpty
            ? const Icon(Icons.person, color: Color(0xFF1CB0F6))
            : SvgPicture.string(svg, fit: BoxFit.cover, alignment: Alignment.topCenter),
      ),
    );

Widget _stars(int n, double size) => Row(mainAxisSize: MainAxisSize.min, children: [
      for (var k = 1; k <= 3; k++)
        Icon(Icons.star_rounded, size: size, color: k <= n ? const Color(0xFFFFC800) : _line),
    ]);

Map<String, String> _avMap(dynamic v) =>
    (v is Map ? v : {}).map((k, x) => MapEntry(k.toString(), x.toString()));

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedState();
}

class _FeedState extends State<FeedScreen> {
  List<Map<String, dynamic>> posts = [];
  Map<String, String> av = {};
  bool loading = true, more = false, busyMore = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool append = false, bool quiet = false}) async {
    if (append) {
      setState(() => busyMore = true);
    } else if (!quiet) {
      setState(() { loading = true; err = ''; });
    }
    final before = (append && posts.isNotEmpty) ? posts.last['id'] : 0;
    final d = await Api.get('/api/feed.php?a=list&before=$before');
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() { loading = false; busyMore = false; err = d['error'].toString(); });
      return;
    }
    final rows = (d['posts'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    setState(() {
      loading = false;
      busyMore = false;
      err = '';
      av.addAll(_avMap(d['av']));
      more = rows.length >= 20;
      if (append) {
        posts.addAll(rows);
      } else {
        posts = rows;
      }
    });
  }

  Future<void> _like(Map<String, dynamic> p) async {
    final was = p['liked'] == true;
    setState(() {
      p['liked'] = !was;
      p['likes'] = (p['likes'] as int) + (was ? -1 : 1);
    });
    final d = await Api.post('/api/feed.php?a=like', {'id': p['id']});
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() {
        p['liked'] = was;
        p['likes'] = (p['likes'] as int) + (was ? 1 : -1);
      });
    }
  }

  Future<void> _menu(String v, Map<String, dynamic> p) async {
    final d = await Api.post('/api/feed.php?a=$v', {'id': p['id']});
    if (!mounted) return;
    if (d['error'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(d['error'].toString())));
      return;
    }
    setState(() => posts.remove(p));
    if (v == 'report') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks. We will review this post.')));
    }
  }

  Future<void> _compose() async {
    final ok = await showModalBottomSheet<bool>(
        context: context, isScrollControlled: true, builder: (_) => const _Compose());
    if (ok == true) _load(quiet: true);
  }

  Future<void> _comments(Map<String, dynamic> p) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SizedBox(height: MediaQuery.of(ctx).size.height * .7, child: _Comments(p['id'] as int)),
      ),
    );
    if (mounted) _load(quiet: true);
  }

  Widget _card(Map<String, dynamic> p) {
    final who = p['who'].toString();
    final liked = p['liked'] == true;
    final lesson = (p['lesson'] ?? '').toString();
    final body = (p['body'] ?? '').toString();
    final mine = p['mine'] == true;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(border: Border.all(color: _line, width: 2), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ZAvatar(uid: (p['uid'] as num?)?.toInt() ?? 0, pv: (p['pv'] as num?)?.toInt() ?? 0, svg: av[who] ?? '', size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p['name'].toString(), style: _f(16, w: FontWeight.w900)),
              Text(_ago((p['ts'] as num).toInt()), style: _f(12, c: _mute)),
            ]),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: _mute),
            onSelected: (v) => _menu(v, p),
            itemBuilder: (_) => [
              PopupMenuItem(value: mine ? 'delete' : 'report', child: Text(mine ? 'Delete' : 'Report')),
            ],
          ),
        ]),
        if (body.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10, right: 8),
            child: Text(body, style: _f(17, w: FontWeight.w600).copyWith(height: 1.35)),
          ),
        if (lesson.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 10, right: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFE6FBF5), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const Icon(Icons.menu_book_rounded, color: _teal),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Finished a lesson', style: _f(12, c: _mute)),
                  Text(lesson, style: _f(15, w: FontWeight.w900)),
                ]),
              ),
              _stars((p['stars'] as num).toInt(), 20),
            ]),
          ),
        const SizedBox(height: 6),
        Row(children: [
          GestureDetector(
            onTap: () => _like(p),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(children: [
                Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? const Color(0xFFFF4B4B) : _mute, size: 24),
                const SizedBox(width: 4),
                Text('${p['likes']}', style: _f(14, w: FontWeight.w800, c: _mute)),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => _comments(p),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(children: [
                const Icon(Icons.mode_comment_outlined, color: _mute, size: 22),
                const SizedBox(width: 4),
                Text('${p['comments']}', style: _f(14, w: FontWeight.w800, c: _mute)),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (err.isNotEmpty) {
      body = Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(err, textAlign: TextAlign.center, style: _f(16)),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _load, child: const Text('Retry')),
        ]),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: () => _load(quiet: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            if (posts.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Text('No posts yet.\nBe the first to share what you learned!',
                    textAlign: TextAlign.center, style: _f(17, c: _mute)),
              ),
            for (final p in posts) _card(p),
            if (more)
              Center(
                child: TextButton(
                  onPressed: busyMore ? null : () => _load(append: true),
                  child: Text(busyMore ? 'Loading...' : 'Load more'),
                ),
              ),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const ZingBottomBar(current: 1),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _compose,
        backgroundColor: _teal,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit_rounded),
        label: Text('Post', style: _f(16, w: FontWeight.w900, c: Colors.white)),
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Row(children: [
              const Icon(Icons.public_rounded, color: _teal, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Zing World', style: _f(26, w: FontWeight.w900)),
                  Text('Learn together. Share what you learned.', style: _f(13, c: _mute)),
                ]),
              ),
            ]),
          ),
          Expanded(child: body),
        ]),
      ),
    );
  }
}

class _Compose extends StatefulWidget {
  const _Compose();
  @override
  State<_Compose> createState() => _ComposeState();
}

class _ComposeState extends State<_Compose> {
  final ctl = TextEditingController();
  List<Map<String, dynamic>> done = [];
  String lid = '', err = '';
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _loadDone();
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  Future<void> _loadDone() async {
    final d = await Api.get('/api/feed.php?a=done');
    if (!mounted || d['lessons'] is! List) return;
    setState(() => done = (d['lessons'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList());
  }

  Future<void> _send() async {
    if (busy) return;
    setState(() { busy = true; err = ''; });
    final d = await Api.post('/api/feed.php?a=post', {'body': ctl.text, 'lesson_id': lid});
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() { busy = false; err = d['error'].toString(); });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('New post', style: _f(22, w: FontWeight.w900)),
          const SizedBox(height: 10),
          TextField(
            controller: ctl,
            maxLength: 280,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: 'Share what you learned...',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
          if (done.isNotEmpty) ...[
            Text('Share a finished lesson (optional)', style: _f(14, c: _mute)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final l in done)
                ChoiceChip(
                  label: Text('${l['title']}'),
                  selected: lid == l['id'].toString(),
                  onSelected: (v) => setState(() => lid = v ? l['id'].toString() : ''),
                ),
            ]),
          ],
          if (err.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: _f(14, c: const Color(0xFFD33131)))),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: busy ? null : _send,
              style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text('POST', style: _f(16, w: FontWeight.w900, c: Colors.white)),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Comments extends StatefulWidget {
  final int id;
  const _Comments(this.id);
  @override
  State<_Comments> createState() => _CommentsState();
}

class _CommentsState extends State<_Comments> {
  final ctl = TextEditingController();
  List<Map<String, dynamic>> list = [];
  Map<String, String> av = {};
  bool loading = true, busy = false;
  String err = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/feed.php?a=comments&id=${widget.id}');
    if (!mounted) return;
    if (d['comments'] is! List) {
      setState(() { loading = false; err = (d['error'] ?? 'Could not load comments.').toString(); });
      return;
    }
    setState(() {
      loading = false;
      av.addAll(_avMap(d['av']));
      list = (d['comments'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    });
  }

  Future<void> _send() async {
    if (busy || ctl.text.trim().isEmpty) return;
    setState(() { busy = true; err = ''; });
    final d = await Api.post('/api/feed.php?a=comment', {'id': widget.id, 'body': ctl.text});
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() { busy = false; err = d['error'].toString(); });
      return;
    }
    ctl.clear();
    setState(() => busy = false);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Comments', style: _f(20, w: FontWeight.w900)),
      ),
      Expanded(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : (list.isEmpty
                ? Center(child: Text('No comments yet.', style: _f(16, c: _mute)))
                : ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                    for (final c in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          ZAvatar(uid: (c['uid'] as num?)?.toInt() ?? 0, pv: (c['pv'] as num?)?.toInt() ?? 0, svg: av[c['who'].toString()] ?? '', size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${c['name']}  \u00b7  ${_ago((c['ts'] as num).toInt())}', style: _f(13, w: FontWeight.w800, c: _mute)),
                              Text(c['body'].toString(), style: _f(16, w: FontWeight.w600)),
                            ]),
                          ),
                        ]),
                      ),
                  ])),
      ),
      if (err.isNotEmpty) Text(err, style: _f(13, c: const Color(0xFFD33131))),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: ctl,
              maxLength: 200,
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Write a comment...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ),
          IconButton(onPressed: busy ? null : _send, icon: const Icon(Icons.send_rounded, color: _teal)),
        ]),
      ),
    ]);
  }
}
