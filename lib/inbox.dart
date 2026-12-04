import 'stats.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'notif.dart';
import 'userprofile.dart';

const Color _teal = Color(0xFF08C49A);
const Color _ink = Color(0xFF3C3C3C);
const Color _mute = Color(0xFF9AA5B1);
const Color _line = Color(0xFFE5E5E5);
const Color _red = Color(0xFFFF4B4B);

TextStyle _f(double size, {FontWeight w = FontWeight.w700, Color c = _ink}) =>
    GoogleFonts.poppins(fontSize: size, fontWeight: w, color: c);

/// Bell icon with a red unread number at its top-right corner. Use: const NotifBell()
class NotifBell extends StatelessWidget {
  const NotifBell({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Notif.unread,
        builder: (c, n, _) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            await Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const InboxScreen()));
            Notif.refresh();
          },
          child: SizedBox(
            width: 46,
            height: 46,
            child: Stack(clipBehavior: Clip.none, children: [
              Center(
                  child: Icon(
                      n > 0
                          ? Icons.notifications_rounded
                          : Icons.notifications_none_rounded,
                      size: 30,
                      color: ZTheme.accent.value)),
              if (n > 0)
                Positioned(
                  right: 1,
                  top: 1,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    constraints: const BoxConstraints(minWidth: 18),
                    decoration: BoxDecoration(
                        color: _red,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white, width: 1.5)),
                    child: Text(n > 99 ? '99+' : '$n',
                        textAlign: TextAlign.center,
                        style: _f(11, w: FontWeight.w900, c: Colors.white)),
                  ),
                ),
            ]),
          ),
        ),
      );
}

class _Cat {
  final String key, label;
  final IconData icon;
  const _Cat(this.key, this.label, this.icon);
}

const List<_Cat> _cats = [
  _Cat('all', 'All', Icons.notifications_rounded),
  _Cat('social', 'Social', Icons.groups_rounded),
  _Cat('learning', 'Learning', Icons.school_rounded),
  _Cat('news', 'News', Icons.campaign_rounded),
];

bool _isNew(Map<String, dynamic> m) => '${m['is_read']}' == '0';

String _catOf(Map<String, dynamic> m) {
  final c = '${m['cat'] ?? 'news'}';
  return (c == 'social' || c == 'learning') ? c : 'news';
}

IconData _kindIcon(Map<String, dynamic> m) {
  switch ('${m['kind'] ?? ''}') {
    case 'follow':
      return Icons.person_add_alt_1_rounded;
    case 'like':
      return Icons.favorite_rounded;
    case 'comment':
      return Icons.chat_bubble_rounded;
    case 'streak':
      return Icons.local_fire_department_rounded;
  }
  switch (_catOf(m)) {
    case 'social':
      return Icons.groups_rounded;
    case 'learning':
      return Icons.school_rounded;
  }
  return Icons.campaign_rounded;
}

Color _kindColor(Map<String, dynamic> m) {
  switch ('${m['kind'] ?? ''}') {
    case 'follow':
      return ZTheme.accent.value;
    case 'like':
      return const Color(0xFFFF4B6E);
    case 'comment':
      return const Color(0xFF1CB0F6);
    case 'streak':
      return const Color(0xFFFFA928);
  }
  switch (_catOf(m)) {
    case 'social':
      return const Color(0xFF1CB0F6);
    case 'learning':
      return const Color(0xFFA560E8);
  }
  return ZTheme.accent.value;
}

String _ago(String raw) {
  final t = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
  if (t == null) return raw.length >= 16 ? raw.substring(0, 16) : raw;
  final s = DateTime.now().difference(t).inSeconds;
  if (s < 60) return 'now';
  if (s < 3600) return '${s ~/ 60}m';
  if (s < 86400) return '${s ~/ 3600}h';
  if (s < 604800) return '${s ~/ 86400}d';
  return raw.length >= 10 ? raw.substring(0, 10) : raw;
}

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxState();
}

class _InboxState extends State<InboxScreen> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? err;
  String tab = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/notif.php?a=list');
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() {
        err = d['error'].toString();
        loading = false;
      });
      return;
    }
    Notif.apply(d);
    setState(() {
      items = (d['items'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      loading = false;
      err = null;
    });
  }

  int _unreadIn(String cat) =>
      items.where((m) => _isNew(m) && (cat == 'all' || _catOf(m) == cat)).length;

  Future<void> _markOne(Map<String, dynamic> m) async {
    if (!_isNew(m)) return;
    setState(() => m['is_read'] = 1);
    await Api.post('/api/notif.php', {'a': 'read', 'id': m['id']});
    Notif.refresh();
  }

  Future<void> _markAll() async {
    final cat = tab;
    setState(() {
      for (final m in items) {
        if (cat == 'all' || _catOf(m) == cat) m['is_read'] = 1;
      }
    });
    await Api.post('/api/notif.php', {'a': 'read', if (cat != 'all') 'cat': cat});
    Notif.refresh();
  }

  Future<void> _clear() async {
    final cat = tab;
    final label = cat == 'all'
        ? 'all notifications'
        : 'all ${_cats.firstWhere((c) => c.key == cat).label.toLowerCase()} notifications';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Delete $label?', style: _f(18, w: FontWeight.w900)),
        content: Text('This cannot be undone.', style: _f(15, w: FontWeight.w600)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Delete', style: TextStyle(color: _red))),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => items.removeWhere((m) => cat == 'all' || _catOf(m) == cat));
    await Api.post('/api/notif.php', {'a': 'delete', 'cat': cat});
    Notif.refresh();
  }

  void _delete(Map<String, dynamic> m) {
    final idx = items.indexOf(m);
    if (idx < 0) return;
    setState(() => items.removeAt(idx));
    final sm = ScaffoldMessenger.of(context);
    sm.clearSnackBars();
    sm
        .showSnackBar(SnackBar(
          content: Text('Notification deleted', style: _f(14, c: Colors.white)),
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () {
              if (!mounted) return;
              setState(() => items.insert(math.min(idx, items.length), m));
            },
          ),
        ))
        .closed
        .then((reason) async {
      if (reason == SnackBarClosedReason.action) return;
      await Api.post('/api/notif.php', {'a': 'delete', 'id': m['id']});
      Notif.refresh();
    });
  }

  void _open(Map<String, dynamic> m) {
    _markOne(m);
    final uid = int.tryParse('${m['actor_id'] ?? 0}') ?? 0;
    final kind = '${m['kind'] ?? ''}';
    if (uid > 0 && (kind == 'follow' || kind == 'like' || kind == 'comment')) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => UserScreen(uid: uid)));
    }
  }

  Widget _chip(_Cat c) {
    final on = tab == c.key;
    final n = _unreadIn(c.key);
    return GestureDetector(
      onTap: () => setState(() => tab = c.key),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
            color: on ? ZTheme.accent.value : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: on ? ZTheme.accent.value : _line, width: 2)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(c.icon, size: 18, color: on ? Colors.white : _mute),
          const SizedBox(width: 6),
          Text(c.label,
              style: _f(14, w: FontWeight.w900, c: on ? Colors.white : _ink)),
          if (n > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              constraints: const BoxConstraints(minWidth: 18),
              decoration:
                  BoxDecoration(color: _red, borderRadius: BorderRadius.circular(10)),
              child: Text(n > 99 ? '99+' : '$n',
                  textAlign: TextAlign.center,
                  style: _f(11, w: FontWeight.w900, c: Colors.white)),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _swipeBg(Alignment a) => Container(
        color: _red,
        alignment: a,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 28),
      );

  Widget _row(Map<String, dynamic> m) {
    final isNew = _isNew(m);
    final col = _kindColor(m);
    return InkWell(
      onTap: () => _open(m),
      child: Container(
        decoration: BoxDecoration(
            color: isNew ? const Color(0xFFF1FBF8) : Colors.white,
            border: const Border(bottom: BorderSide(color: Color(0xFFF0F0F0)))),
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 48,
            height: 48,
            decoration:
                BoxDecoration(color: col.withAlpha(36), shape: BoxShape.circle),
            child: Icon(_kindIcon(m), color: col, size: 26),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                    child: Text('${m['title'] ?? ''}',
                        style: _f(16, w: FontWeight.w900))),
                if (isNew)
                  Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(left: 6),
                      decoration:
                          BoxDecoration(color: ZTheme.accent.value, shape: BoxShape.circle)),
              ]),
              const SizedBox(height: 2),
              Text('${m['body'] ?? ''}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: _f(14, w: FontWeight.w600, c: const Color(0xFF5A6773))),
              const SizedBox(height: 4),
              Text(_ago('${m['created_at'] ?? ''}'), style: _f(12, c: _mute)),
            ]),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Delete',
            icon: const Icon(Icons.close_rounded, size: 20, color: _mute),
            onPressed: () => _delete(m),
          ),
        ]),
      ),
    );
  }

  Widget _empty() {
    final c = _cats.firstWhere((x) => x.key == tab);
    final text = tab == 'social'
        ? 'New followers, likes and comments appear here.'
        : tab == 'learning'
            ? 'Streaks and study reminders appear here.'
            : tab == 'news'
                ? 'Announcements from Zing appear here.'
                : 'No notifications yet.';
    return Column(children: [
      Container(
        width: 84,
        height: 84,
        decoration: const BoxDecoration(color: Color(0xFFE6F8F2), shape: BoxShape.circle),
        child: Icon(c.icon, size: 42, color: ZTheme.accent.value),
      ),
      const SizedBox(height: 14),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Text(text,
            textAlign: TextAlign.center, style: _f(16, w: FontWeight.w700, c: _mute)),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final shown = items.where((m) => tab == 'all' || _catOf(m) == tab).toList();
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (err != null) {
      body = Center(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(err!, textAlign: TextAlign.center, style: _f(15))));
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        child: shown.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [const SizedBox(height: 90), _empty()])
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: shown.length,
                itemBuilder: (c, i) {
                  final m = shown[i];
                  return Dismissible(
                    key: ValueKey('n${m['id']}'),
                    direction: DismissDirection.horizontal,
                    background: _swipeBg(Alignment.centerLeft),
                    secondaryBackground: _swipeBg(Alignment.centerRight),
                    onDismissed: (_) => _delete(m),
                    child: _row(m),
                  );
                }),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: _ink),
        title: Text('Notifications', style: _f(20, w: FontWeight.w900)),
        actions: [
          if (items.isNotEmpty) ...[
            IconButton(
                tooltip: 'Mark all as read',
                icon: const Icon(Icons.done_all_rounded),
                onPressed: _markAll),
            IconButton(
                tooltip: 'Delete all',
                icon: const Icon(Icons.delete_sweep_rounded),
                onPressed: _clear),
          ],
        ],
      ),
      body: Column(children: [
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 4, 8, 6),
            children: [for (final c in _cats) _chip(c)],
          ),
        ),
        Expanded(child: body),
      ]),
    );
  }
}
