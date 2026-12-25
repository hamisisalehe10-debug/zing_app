import 'stories.dart';
import 'package:flutter/material.dart';
import 'extras.dart';
import 'teacher.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';

const Color _teal = Color(0xFF08C49A);
const Color _ink = Color(0xFF101F35);
const Color _grey = Color(0xFF8A97A6);
const Color _red = Color(0xFFFF4B4B);

TextStyle _f(double s, {FontWeight w = FontWeight.w700, Color c = _ink}) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

List<Map<String, dynamic>> _list(dynamic x) => (x as List? ?? [])
    .map((e) => Map<String, dynamic>.from(e as Map))
    .toList();

String _ago(int ts) {
  final t = DateTime.fromMillisecondsSinceEpoch(ts * 1000);
  return '${t.day}/${t.month} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: _ink),
            title: Text('Admin', style: _f(22, w: FontWeight.w900)),
            actions: [
              IconButton(
                  tooltip: 'Hadithi',
                  icon: const Icon(Icons.auto_stories_outlined),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute<void>(builder: (_) => const StoryStudio()))),
              IconButton(
                  tooltip: 'Answer reports',
                  icon: const Icon(Icons.flag_outlined),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute<void>(builder: (_) => const ReportsAdminScreen()))),
              IconButton(
                  tooltip: 'Teacher requests',
                  icon: const Icon(Icons.school_outlined),
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute<void>(builder: (_) => const TeacherAdminScreen()))),
            ],
            bottom: TabBar(
              labelColor: _teal,
              indicatorColor: _teal,
              unselectedLabelColor: _grey,
              labelStyle: _f(15, w: FontWeight.w900),
              tabs: const [Tab(text: 'Reports'), Tab(text: 'Feedback')],
            ),
          ),
          body: const TabBarView(children: [_Reports(), _FeedbackList()]),
        ),
      );
}

class _Reports extends StatefulWidget {
  const _Reports();
  @override
  State<_Reports> createState() => _ReportsState();
}

class _ReportsState extends State<_Reports> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/admin.php?a=reports');
    if (!mounted) return;
    setState(() {
      loading = false;
      err = d['error']?.toString();
      if (d['error'] == null) items = _list(d['items']);
    });
  }

  Future<void> _resolve(Map<String, dynamic> r) async {
    final d = await Api.post(
        '/api/admin.php', {'a': 'resolve', 'id': (r['id'] as num).toInt()});
    if (!mounted) return;
    if (d['ok'] == true) setState(() => items.remove(r));
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: _teal));
    }
    if (err != null) {
      return Center(child: Text(err!, style: _f(15)));
    }
    return RefreshIndicator(
      color: _teal,
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(children: [
              Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                      child: Text('No open reports.',
                          style: _f(16, c: _grey))))
            ])
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (c, i) {
                final r = items[i];
                final body = '${r['body'] ?? ''}';
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF7F8FA),
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${r['reported'] ?? '?'} reported by ${r['reporter'] ?? '?'}',
                            style: _f(16, w: FontWeight.w900)),
                        const SizedBox(height: 2),
                        Text(
                            '${r['reason'] ?? ''} · ${_ago((r['created_at'] as num).toInt())} · ${r['total']} total report(s) on this user',
                            style: _f(12, w: FontWeight.w600, c: _grey)),
                        if (body.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(body, style: _f(15, w: FontWeight.w600)),
                        ],
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                              onPressed: () => _resolve(r),
                              child: Text('Mark handled',
                                  style: _f(14, w: FontWeight.w900, c: _red))),
                        ),
                      ]),
                );
              }),
    );
  }
}

class _FeedbackList extends StatefulWidget {
  const _FeedbackList();
  @override
  State<_FeedbackList> createState() => _FeedbackListState();
}

class _FeedbackListState extends State<_FeedbackList> {
  List<Map<String, dynamic>> items = [];
  bool loading = true;
  String? err;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/admin.php?a=feedback');
    if (!mounted) return;
    setState(() {
      loading = false;
      err = d['error']?.toString();
      if (d['error'] == null) items = _list(d['items']);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: _teal));
    }
    if (err != null) {
      return Center(child: Text(err!, style: _f(15)));
    }
    return RefreshIndicator(
      color: _teal,
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(children: [
              Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                      child: Text('No feedback yet.', style: _f(16, c: _grey))))
            ])
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (c, i) {
                final r = items[i];
                final stars = (r['rating'] as num?)?.toInt() ?? 0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                      color: const Color(0xFFF7F8FA),
                      borderRadius: BorderRadius.circular(16)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                            TextSpan(children: [
                              TextSpan(text: '${r['name'] ?? '?'}  ·  ${r['type']}'),
                              if (stars > 0) ...[
                                TextSpan(text: '  ·  $stars '),
                                const WidgetSpan(
                                    alignment: PlaceholderAlignment.middle,
                                    child: Icon(Icons.star_rounded,
                                        size: 16, color: Color(0xFFF5A623))),
                              ],
                            ]),
                            style: _f(15, w: FontWeight.w900)),
                        Text('${r['email'] ?? ''}  ·  ${r['created_at']}',
                            style: _f(12, w: FontWeight.w600, c: _grey)),
                        const SizedBox(height: 8),
                        Text('${r['msg']}', style: _f(15, w: FontWeight.w600)),
                      ]),
                );
              }),
    );
  }
}
