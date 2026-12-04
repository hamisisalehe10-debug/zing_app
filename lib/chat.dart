import 'stats.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'bottombar.dart';

const Color _teal = Color(0xFF08C49A);
const Color _ink = Color(0xFF101F35);
const Color _grey = Color(0xFF8A97A6);
const Color _red = Color(0xFFFF4B4B);
const Color _orange = Color(0xFFFFA928);

TextStyle _f(double s, {FontWeight w = FontWeight.w700, Color c = _ink}) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

List<Map<String, dynamic>> _list(dynamic x) => (x as List? ?? [])
    .map((e) => Map<String, dynamic>.from(e as Map))
    .toList();

String _stamp(int ts) {
  final t = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
  final n = DateTime.now();
  if (t.year == n.year && t.month == n.month && t.day == n.day) {
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }
  return '${t.day}/${t.month}';
}

/// Shared unread counter (badge on the bottom bar).
class Chat {
  static final ValueNotifier<int> unread = ValueNotifier<int>(0);
  static Future<void> refreshUnread() async {
    try {
      final d = await Api.get('/api/chat.php?a=unread');
      final u = d['unread'];
      if (u is num) unread.value = u.toInt();
    } catch (_) {}
  }
}

class _Av extends StatelessWidget {
  final int uid, pv;
  final String name;
  final bool photo;
  final double size;
  const _Av(
      {required this.uid,
      required this.name,
      required this.photo,
      required this.pv,
      this.size = 48});

  @override
  Widget build(BuildContext context) {
    const pal = [
      Color(0xFF08C49A), Color(0xFFFFB400), Color(0xFFFF6B3D),
      Color(0xFF3D9BFF), Color(0xFF8B7CFF), Color(0xFFE5484D)
    ];
    final t = name.trim();
    final ini = t.isEmpty ? '?' : String.fromCharCode(t.runes.first).toUpperCase();
    final fb = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        color: pal[uid % pal.length],
        child: Text(ini, style: _f(size * .45, w: FontWeight.w900, c: Colors.white)));
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: photo
            ? Image.network('$baseUrl/api/avatar.php?a=get&u=$uid&v=$pv',
                headers: Api.imgHeaders,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fb)
            : fb,
      ),
    );
  }
}

Widget _streakChip(int n) => n <= 0
    ? const SizedBox.shrink()
    : Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.local_fire_department_rounded, size: 18, color: _orange),
        Text('$n', style: _f(13, w: FontWeight.w900, c: _orange)),
      ]);

// ---------------------------------------------------------------- list

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});
  @override
  State<ChatListScreen> createState() => _ChatListState();
}

class _ChatListState extends State<ChatListScreen> {
  List<Map<String, dynamic>> threads = [];
  List<Map<String, dynamic>> found = [];
  bool loading = true;
  String? err;
  final search = TextEditingController();
  Timer? _t, _deb;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 8), (_) {
      if (search.text.trim().isEmpty) _load();
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _deb?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/chat.php?a=threads');
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() {
        loading = false;
        if (threads.isEmpty) err = d['error'].toString();
      });
      return;
    }
    final u = d['unread'];
    if (u is num) Chat.unread.value = u.toInt();
    setState(() {
      threads = _list(d['items']);
      loading = false;
      err = null;
    });
  }

  void _onChanged(String v) {
    _deb?.cancel();
    final s = v.trim();
    if (s.length < 2) {
      setState(() => found = []);
      return;
    }
    _deb = Timer(const Duration(milliseconds: 350), () async {
      final d = await Api.get('/api/chat.php?a=users&q=${Uri.encodeQueryComponent(s)}');
      if (!mounted || search.text.trim() != s) return;
      setState(() => found = d['error'] == null ? _list(d['items']) : []);
    });
  }

  Future<void> _open(Map<String, dynamic> p) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ChatScreen(
            uid: (p['uid'] as num).toInt(),
            name: '${p['name']}',
            photo: p['photo'] == true,
            pv: (p['pv'] as num?)?.toInt() ?? 0)));
    if (!mounted) return;
    search.clear();
    setState(() => found = []);
    _load();
  }

  Widget _row(Map<String, dynamic> p, {required bool thread}) {
    final unread = (p['unread'] as num?)?.toInt() ?? 0;
    final streak = (p['streak'] as num?)?.toInt() ?? 0;
    String sub;
    if (thread) {
      sub = '${p['mine'] == true ? 'You: ' : ''}${p['last'] ?? ''}';
    } else {
      sub = '${p['xp'] ?? 0} XP total';
    }
    return InkWell(
      onTap: () => _open(p),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(children: [
          _Av(
              uid: (p['uid'] as num).toInt(),
              name: '${p['name']}',
              photo: p['photo'] == true,
              pv: (p['pv'] as num?)?.toInt() ?? 0),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                    child: Text('${p['name']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _f(17, w: FontWeight.w800))),
                const SizedBox(width: 6),
                _streakChip(streak),
              ]),
              const SizedBox(height: 2),
              Text(sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _f(14,
                      w: unread > 0 ? FontWeight.w800 : FontWeight.w600,
                      c: unread > 0 ? _ink : _grey)),
            ]),
          ),
          if (thread)
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(_stamp((p['ts'] as num).toInt()), style: _f(12, c: _grey)),
              const SizedBox(height: 4),
              if (unread > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  constraints: const BoxConstraints(minWidth: 18),
                  decoration:
                      BoxDecoration(color: _red, borderRadius: BorderRadius.circular(10)),
                  child: Text(unread > 99 ? '99+' : '$unread',
                      textAlign: TextAlign.center,
                      style: _f(11, w: FontWeight.w900, c: Colors.white)),
                ),
            ]),
        ]),
      ),
    );
  }

  Widget _body() {
    if (loading) return Center(child: CircularProgressIndicator(color: ZTheme.accent.value));
    final searching = search.text.trim().length >= 2;
    final data = searching ? found : threads;
    if (err != null && !searching && threads.isEmpty) {
      return Center(child: Text(err!, textAlign: TextAlign.center, style: _f(15)));
    }
    if (data.isEmpty) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Text(
            searching
                ? 'No one found with that name.'
                : 'No chats yet. Search for a name above to start one.',
            textAlign: TextAlign.center,
            style: _f(16, c: _grey)),
      ));
    }
    return RefreshIndicator(
      color: ZTheme.accent.value,
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: data.length,
        itemBuilder: (c, i) => _row(data[i], thread: !searching),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
                  child: Text('Chats', style: _f(28, w: FontWeight.w900)))),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: search,
              onChanged: _onChanged,
              style: _f(16, w: FontWeight.w600),
              decoration: InputDecoration(
                hintText: 'Search people by name',
                prefixIcon: const Icon(Icons.search_rounded, color: _grey),
                filled: true,
                fillColor: const Color(0xFFF0F2F5),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(child: _body()),
        ]),
      ),
      bottomNavigationBar: kb ? null : const ZingBottomBar(current: 2),
    );
  }
}

// ---------------------------------------------------------------- conversation

class ChatScreen extends StatefulWidget {
  final int uid;
  final String name;
  final bool photo;
  final int pv;
  const ChatScreen(
      {super.key,
      required this.uid,
      required this.name,
      this.photo = false,
      this.pv = 0});
  @override
  State<ChatScreen> createState() => _ChatState();
}

class _ChatState extends State<ChatScreen> {
  final List<Map<String, dynamic>> msgs = [];
  Map<String, dynamic>? peer;
  bool blocked = false;
  final box = TextEditingController();
  Timer? _t;
  int lastId = 0;
  bool _busy = false;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _poll();
    _t = Timer.periodic(const Duration(seconds: 4), (_) => _poll());
  }

  @override
  void dispose() {
    _t?.cancel();
    box.dispose();
    super.dispose();
  }

  Future<void> _poll() async {
    if (_busy) return;
    _busy = true;
    try {
      final d = await Api.get('/api/chat.php?a=msgs&u=${widget.uid}&after=$lastId');
      if (!mounted) return;
      if (d['error'] != null) {
        setState(() => loading = false);
        return;
      }
      final fresh = _list(d['items']);
      setState(() {
        if (d['peer'] is Map) peer = Map<String, dynamic>.from(d['peer'] as Map);
        blocked = d['blocked'] == true;
        for (final m in fresh) {
          final id = (m['id'] as num).toInt();
          if (id > lastId) lastId = id;
          if (msgs.any((x) => (x['id'] as num).toInt() == id)) continue;
          final i = msgs.indexWhere((x) =>
              x['cid'] != null &&
              x['cid'] == m['cid'] &&
              (x['pending'] == true || x['failed'] == true));
          if (i >= 0) {
            msgs[i] = m;
          } else {
            msgs.add(m);
          }
        }
        loading = false;
      });
      final u = d['unread'];
      if (u is num) Chat.unread.value = u.toInt();
      // Connection works again: retry anything that could not be sent.
      for (final m in msgs.where((x) => x['failed'] == true).toList()) {
        _deliver(m);
      }
    } finally {
      _busy = false;
    }
  }

  Future<void> _send({String kind = 'text'}) async {
    final text = box.text.trim();
    if (kind == 'text' && text.isEmpty) return;
    if (blocked) {
      _toast('Unblock this person to message them.');
      return;
    }
    final now = DateTime.now();
    final m = <String, dynamic>{
      'id': -now.millisecondsSinceEpoch,
      'cid': '${now.microsecondsSinceEpoch}u${widget.uid}',
      'mine': true,
      'kind': kind,
      'body': kind == 'streak' ? 'Sharing my streak...' : text,
      'ts': now.millisecondsSinceEpoch ~/ 1000,
    };
    setState(() => msgs.add(m));
    if (kind == 'text') box.clear();
    await _deliver(m);
  }

  Future<void> _deliver(Map<String, dynamic> m) async {
    setState(() {
      m['pending'] = true;
      m['failed'] = false;
    });
    final d = await Api.post('/api/chat.php', {
      'a': 'send',
      'to': widget.uid,
      'body': m['kind'] == 'text' ? m['body'] : '',
      'kind': m['kind'],
      'cid': m['cid'],
    });
    if (!mounted) return;
    setState(() {
      if (d['ok'] == true) {
        m['pending'] = false;
        m['id'] = (d['id'] as num).toInt();
      } else {
        m['pending'] = false;
        m['failed'] = true;
      }
    });
    if (d['ok'] == true) _poll();
  }

  void _toast(String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t, style: _f(14, c: Colors.white))));
  }

  Future<void> _toggleBlock() async {
    final d = await Api.post('/api/chat.php',
        {'a': blocked ? 'unblock' : 'block', 'to': widget.uid});
    if (!mounted) return;
    if (d['ok'] == true) {
      setState(() => blocked = d['blocked'] == true);
      Chat.refreshUnread();
      _toast(blocked ? 'Blocked.' : 'Unblocked.');
    } else {
      _toast((d['error'] ?? 'Try again.').toString());
    }
  }

  Future<void> _report(Map<String, dynamic>? m) async {
    const reasons = ['Spam', 'Bullying or abuse', 'Inappropriate content', 'Other'];
    final r = await showModalBottomSheet<String>(
        context: context,
        builder: (c) => SafeArea(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Report', style: _f(18, w: FontWeight.w900))),
          for (final x in reasons)
            ListTile(
                title: Text(x, style: _f(16)),
                onTap: () => Navigator.pop(c, x)),
        ])));
    if (r == null) return;
    final id = m == null ? 0 : (m['id'] as num).toInt();
    final d = await Api.post('/api/chat.php', {
      'a': 'report',
      'to': widget.uid,
      'msg': id > 0 ? id : 0,
      'reason': r
    });
    if (!mounted) return;
    _toast(d['ok'] == true
        ? 'Thanks, we will review it.'
        : (d['error'] ?? 'Not sent. Try again.').toString());
  }

  Widget _bubble(Map<String, dynamic> m) {
    final mine = m['mine'] == true;
    final streak = m['kind'] == 'streak';
    final failed = m['failed'] == true;
    final pending = m['pending'] == true;
    final bg = mine ? ZTheme.accent.value : const Color(0xFFF0F2F5);
    final fg = mine ? Colors.white : _ink;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onTap: failed ? () => _deliver(m) : null,
        onLongPress: mine ? null : () => _report(m),
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * .75),
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (streak)
                        Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Icon(Icons.local_fire_department_rounded,
                                color: mine ? Colors.white : _orange, size: 22)),
                      Flexible(
                          child: Text('${m['body'] ?? ''}',
                              style: _f(15, w: FontWeight.w600, c: fg))),
                    ]),
                const SizedBox(height: 2),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  if (failed) ...[
                    Icon(Icons.error_outline_rounded,
                        size: 14, color: mine ? Colors.white : _red),
                    const SizedBox(width: 4),
                    Text('Not sent. Tap to retry', style: _f(11, c: fg)),
                  ] else if (pending)
                    Icon(Icons.schedule_rounded, size: 13, color: fg.withAlpha(180))
                  else
                    Text(_stamp((m['ts'] as num).toInt()),
                        style: _f(11, w: FontWeight.w600, c: fg.withAlpha(180))),
                ]),
              ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = '${peer?['name'] ?? widget.name}';
    final streak = (peer?['streak'] as num?)?.toInt() ?? 0;
    final xp = (peer?['xp'] as num?)?.toInt();
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: _ink),
        titleSpacing: 0,
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'block') {
                _toggleBlock();
              } else {
                _report(null);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'report', child: Text('Report')),
              PopupMenuItem(
                  value: 'block', child: Text(blocked ? 'Unblock' : 'Block')),
            ],
          ),
        ],
        title: Row(children: [
          _Av(
              uid: widget.uid,
              name: name,
              photo: widget.photo,
              pv: widget.pv,
              size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: _f(17, w: FontWeight.w900)),
              if (peer != null)
                Row(children: [
                  _streakChip(streak),
                  if (xp != null) Text('  $xp XP', style: _f(12, w: FontWeight.w700, c: _grey)),
                ]),
            ]),
          ),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: loading
              ? Center(child: CircularProgressIndicator(color: ZTheme.accent.value))
              : msgs.isEmpty
                  ? Center(
                      child: Text('Say hello to $name', style: _f(16, c: _grey)))
                  : ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      itemCount: msgs.length,
                      itemBuilder: (c, i) => _bubble(msgs[msgs.length - 1 - i]),
                    ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 8, 8),
            child: Row(children: [
              IconButton(
                tooltip: 'Share my streak',
                icon: const Icon(Icons.local_fire_department_rounded,
                    color: _orange, size: 28),
                onPressed: () => _send(kind: 'streak'),
              ),
              Expanded(
                child: TextField(
                  controller: box,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  style: _f(16, w: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: 'Message',
                    filled: true,
                    fillColor: const Color(0xFFF0F2F5),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.send_rounded, color: ZTheme.accent.value, size: 28),
                onPressed: () => _send(),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
