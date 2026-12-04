import 'stats.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'avatar.dart';
import 'bottombar.dart';
import 'find.dart';
import 'social.dart';
import 'userprofile.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});
  @override
  State<FeedScreen> createState() => _FeedState();
}

class _FeedState extends State<FeedScreen> {
  final sc = ScrollController();
  Timer? timer;
  List<Map<String, dynamic>> posts = [];
  Map<String, String> av = {};
  bool loading = true, more = false, busyMore = false;
  String err = '', tab = 'world';
  int fresh = 0;

  @override
  void initState() {
    super.initState();
    sc.addListener(() {
      if (more && !busyMore && sc.hasClients && sc.position.pixels > sc.position.maxScrollExtent - 400) {
        _load(append: true);
      }
    });
    timer = Timer.periodic(const Duration(seconds: 30), (_) => _poll());
    _load();
  }

  @override
  void dispose() {
    timer?.cancel();
    sc.dispose();
    super.dispose();
  }

  void _snack(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _poll() async {
    if (!mounted || loading) return;
    final after = posts.isEmpty ? 0 : posts.first['id'];
    final d = await Api.get('/api/feed.php?a=new&after=$after&tab=$tab');
    if (!mounted || d['error'] != null) return;
    final n = (d['n'] as num?)?.toInt() ?? 0;
    if (n != fresh) setState(() => fresh = n);
  }

  Future<void> _load({bool append = false, bool quiet = false}) async {
    if (append) {
      setState(() => busyMore = true);
    } else if (!quiet) {
      setState(() { loading = true; err = ''; });
    }
    final before = (append && posts.isNotEmpty) ? posts.last['id'] : 0;
    final d = await Api.get('/api/feed.php?a=list&tab=$tab&before=$before');
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() {
        loading = false;
        busyMore = false;
        if (posts.isEmpty) err = d['error'].toString();
      });
      return;
    }
    final rows = (d['posts'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    setState(() {
      loading = false;
      busyMore = false;
      err = '';
      av.addAll(avMap(d['av']));
      more = rows.length >= 20;
      if (append) {
        posts.addAll(rows);
      } else {
        posts = rows;
        fresh = 0;
      }
    });
  }

  void _setTab(String t) {
    if (tab == t) return;
    setState(() { tab = t; posts = []; fresh = 0; });
    _load();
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

  Future<void> _follow(Map<String, dynamic> p) async {
    final uid = p['uid'];
    setState(() { for (final x in posts) { if (x['uid'] == uid) x['fol'] = true; } });
    final d = await Api.post('/api/feed.php?a=follow', {'id': uid});
    if (!mounted) return;
    final on = d['error'] == null && d['following'] == true;
    setState(() { for (final x in posts) { if (x['uid'] == uid) x['fol'] = on; } });
    if (d['error'] != null) _snack(d['error'].toString());
  }

  Future<void> _menu(String v, Map<String, dynamic> p) async {
    final d = await Api.post('/api/feed.php?a=$v', {'id': p['id']});
    if (!mounted) return;
    if (d['error'] != null) {
      _snack(d['error'].toString());
      return;
    }
    setState(() => posts.remove(p));
    if (v == 'report') _snack('Thanks. We will review this post.');
  }

  Future<void> _user(int uid) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => UserScreen(uid: uid)));
    if (mounted) _load(quiet: true);
  }

  Future<void> _compose() async {
    final ok = await showModalBottomSheet<bool>(
        context: context, isScrollControlled: true, builder: (_) => const _Compose());
    if (ok == true) {
      _snack('Posted!');
      _load(quiet: true);
      _top();
    }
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

  Future<void> _find() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FindScreen()));
    if (mounted) _load(quiet: true);
  }

  Widget _composer() => GestureDetector(
        onTap: _compose,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
              color: const Color(0xFFF3FBF8),
              border: Border.all(color: ZTheme.accent.value, width: 2),
              borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            Icon(Icons.edit_rounded, color: ZTheme.accent.value),
            const SizedBox(width: 12),
            Expanded(child: Text('What did you learn today?', style: zf(16, c: zMute))),
            Text('POST', style: zf(14, w: FontWeight.w900, c: ZTheme.accent.value)),
          ]),
        ),
      );

  void _top() {
    if (sc.hasClients) sc.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    _load(quiet: true);
  }

  Widget _card(Map<String, dynamic> p) {
    final uid = (p['uid'] as num).toInt();
    final who = p['who'].toString();
    final liked = p['liked'] == true;
    final lesson = (p['lesson'] ?? '').toString();
    final body = (p['body'] ?? '').toString();
    final mine = p['mine'] == true;
    final fol = p['fol'] == true;
    final flag = flagOf((p['cc'] ?? '').toString());
    final head = p['name'].toString() + (flag.isEmpty ? '' : '  ' + flag);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(border: Border.all(color: zLine, width: 2), borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _user(uid),
              child: Row(children: [
                ZAvatar(uid: uid, pv: (p['pv'] as num?)?.toInt() ?? 0, svg: av[who] ?? '', size: 42),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(head, style: zf(16, w: FontWeight.w900), overflow: TextOverflow.ellipsis),
                    Text(ago((p['ts'] as num).toInt()), style: zf(12, c: zMute)),
                  ]),
                ),
              ]),
            ),
          ),
          if (!mine && !fol)
            TextButton(
              onPressed: () => _follow(p),
              child: Text('Follow', style: zf(14, w: FontWeight.w900, c: ZTheme.accent.value)),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: zMute),
            onSelected: (v) => _menu(v, p),
            itemBuilder: (_) => [
              PopupMenuItem(value: mine ? 'delete' : 'report', child: Text(mine ? 'Delete' : 'Report')),
            ],
          ),
        ]),
        if (body.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10, right: 8),
            child: Text(body, style: zf(17, w: FontWeight.w600).copyWith(height: 1.35)),
          ),
        if (lesson.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 10, right: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFE6FBF5), borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              Icon(Icons.menu_book_rounded, color: ZTheme.accent.value),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Finished a lesson', style: zf(12, c: zMute)),
                  Text(lesson, style: zf(15, w: FontWeight.w900)),
                ]),
              ),
              starsRow((p['stars'] as num).toInt(), 20),
            ]),
          ),
        const SizedBox(height: 6),
        Row(children: [
          GestureDetector(
            onTap: () => _like(p),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(children: [
                Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? const Color(0xFFFF4B4B) : zMute, size: 24),
                const SizedBox(width: 4),
                Text('${p['likes']}', style: zf(14, w: FontWeight.w800, c: zMute)),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => _comments(p),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Row(children: [
                const Icon(Icons.mode_comment_outlined, color: zMute, size: 22),
                const SizedBox(width: 4),
                Text('${p['comments']}', style: zf(14, w: FontWeight.w800, c: zMute)),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }

  Widget _tabBtn(String t, String label) {
    final on = tab == t;
    return GestureDetector(
      onTap: () => _setTab(t),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: BoxDecoration(
          color: on ? ZTheme.accent.value : Colors.white,
          border: Border.all(color: on ? ZTheme.accent.value : zLine, width: 2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: zf(14, w: FontWeight.w800, c: on ? Colors.white : zMute)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget list;
    if (loading) {
      list = const Center(child: CircularProgressIndicator());
    } else if (err.isNotEmpty && posts.isEmpty) {
      list = Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(err, textAlign: TextAlign.center, style: zf(16)),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _load, child: const Text('Retry')),
        ]),
      );
    } else {
      list = RefreshIndicator(
        onRefresh: () => _load(quiet: true),
        child: ListView(
          controller: sc,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 90),
          children: [
            _composer(),
            if (posts.isEmpty)
              Padding(
                padding: const EdgeInsets.all(40),
                child: Text(
                    tab == 'following'
                        ? 'Follow learners to see their posts here.\nTap the + person icon to find learners.'
                        : 'No posts yet.\nBe the first to share what you learned!',
                    textAlign: TextAlign.center,
                    style: zf(17, c: zMute)),
              ),
            for (final p in posts) _card(p),
            if (busyMore) const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const ZingBottomBar(current: 2),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _compose,
        backgroundColor: ZTheme.accent.value,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit_rounded),
        label: Text('Post', style: zf(16, w: FontWeight.w900, c: Colors.white)),
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: Row(children: [
              Icon(Icons.public_rounded, color: ZTheme.accent.value, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Zing World', style: zf(26, w: FontWeight.w900)),
                  Text('Learn together. Share what you learned.', style: zf(13, c: zMute)),
                ]),
              ),
              IconButton(
                onPressed: _find,
                icon: Icon(Icons.person_add_alt_1_rounded, color: ZTheme.accent.value, size: 28),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(children: [_tabBtn('world', 'World'), _tabBtn('following', 'Following')]),
          ),
          Expanded(
            child: Stack(children: [
              list,
              if (fresh > 0)
                Positioned(
                  top: 84,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: GestureDetector(
                      onTap: _top,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: ZTheme.accent.value,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6)],
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Text(fresh >= 99 ? '99+ new posts' : '$fresh new post${fresh == 1 ? '' : 's'}',
                              style: zf(14, w: FontWeight.w900, c: Colors.white)),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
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
          Text('New post', style: zf(22, w: FontWeight.w900)),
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
            Text('Share a finished lesson (optional)', style: zf(14, c: zMute)),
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
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: zf(14, c: const Color(0xFFD33131)))),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: busy ? null : _send,
              style: ElevatedButton.styleFrom(
                backgroundColor: ZTheme.accent.value,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text('POST', style: zf(16, w: FontWeight.w900, c: Colors.white)),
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
      av.addAll(avMap(d['av']));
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
      Padding(padding: const EdgeInsets.all(16), child: Text('Comments', style: zf(20, w: FontWeight.w900))),
      Expanded(
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : (list.isEmpty
                ? Center(child: Text('No comments yet.', style: zf(16, c: zMute)))
                : ListView(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                    for (final c in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          ZAvatar(
                              uid: (c['uid'] as num?)?.toInt() ?? 0,
                              pv: (c['pv'] as num?)?.toInt() ?? 0,
                              svg: av[c['who'].toString()] ?? '',
                              size: 36),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${c['name']}  \u00b7  ${ago((c['ts'] as num).toInt())}',
                                  style: zf(13, w: FontWeight.w800, c: zMute)),
                              Text(c['body'].toString(), style: zf(16, w: FontWeight.w600)),
                            ]),
                          ),
                        ]),
                      ),
                  ])),
      ),
      if (err.isNotEmpty) Text(err, style: zf(13, c: const Color(0xFFD33131))),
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
          IconButton(onPressed: busy ? null : _send, icon: Icon(Icons.send_rounded, color: ZTheme.accent.value)),
        ]),
      ),
    ]);
  }
}
