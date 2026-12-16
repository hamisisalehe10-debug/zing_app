import 'search.dart';
import 'seasonal.dart';
import 'stats.dart';
import 'topic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'api.dart';
import 'bottombar.dart';
import 'lesson.dart';
import 'books.dart';
import 'inbox.dart';
import 'updater.dart';
import 'lang.dart';

const Color _b1 = Color(0xFF0B79C7);
const Color _bar = Color(0xFF6AB7E8);
const Color _ink = Color(0xFF1B2A41);
const Color _mut = Color(0xFF8A97A6);

TextStyle _p(double s, FontWeight w, Color c) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

List<Map<String, dynamic>> _list(dynamic x) => (x as List? ?? [])
    .map((e) => Map<String, dynamic>.from(e as Map))
    .toList();

Widget _cover(String url) {
  final fb = Container(
      color: const Color(0xFFDDEBF8),
      alignment: Alignment.center,
      child: Icon(Icons.menu_book_rounded, size: 40, color: ZTheme.accent.value));
  if (url.isEmpty) return fb;
  return Image.network(url,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (_, __, ___) => fb,
      loadingBuilder: (c, w, pr) =>
          pr == null ? w : Container(color: const Color(0xFFEAF2FB)));
}

BoxDecoration _cardBox() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    boxShadow: const [
      BoxShadow(color: Color(0x1A1E3C64), blurRadius: 10, offset: Offset(0, 3))
    ]);

// ------------------------------------------------------------ home

class CatalogHomeScreen extends StatefulWidget {
  const CatalogHomeScreen({super.key});
  @override
  State<CatalogHomeScreen> createState() => _CatHomeState();
}

class _CatHomeState extends State<CatalogHomeScreen> {
  List<Map<String, dynamic>> subs = [];
  bool loading = true;
  String? err;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => Updater.check(context));
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/catalog.php?a=subjects');
    if (!mounted) return;
    setState(() {
      loading = false;
      if (d['ok'] == true) {
        subs = _list(d['items']);
        err = null;
      } else if (subs.isEmpty) {
        err = (d['error'] ??
                tr('Could not load subjects. Pull down to retry.',
                    'Imeshindwa kupakia masomo. Vuta chini kujaribu tena.'))
            .toString();
      }
    });
  }

  Widget _card(Map<String, dynamic> s) {
    final n = (s['n'] as num?)?.toInt() ?? 0;
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) =>
              CatalogSubjectScreen(k: '${s['k']}', name: '${s['name']}'))),
      child: Container(
        decoration: _cardBox(),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(aspectRatio: 1.55, child: _cover('${s['cover'] ?? ''}')),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('${s['name']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _p(15, FontWeight.w700, _ink)),
                    if (n > 0)
                      Text(n.toString() + ' ' + tr('topics', 'mada'),
                          style: _p(12, FontWeight.w500, _mut)),
                  ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _body() {
    if (loading) {
      return Center(child: CircularProgressIndicator(color: ZTheme.accent.value));
    }
    if (err != null || subs.isEmpty) {
      return RefreshIndicator(
        color: ZTheme.accent.value,
        onRefresh: _load,
        child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                      child: Text(err ?? tr('No subjects yet.', 'Bado hakuna masomo.'),
                          textAlign: TextAlign.center,
                          style: _p(15, FontWeight.w500, _mut))))
            ]),
      );
    }
    return RefreshIndicator(
      color: ZTheme.accent.value,
      onRefresh: _load,
      child: GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: .92),
          itemCount: subs.length,
          itemBuilder: (c, i) => _card(subs[i])),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFFBFCFE),
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
              child: Row(children: [
                SeasonLogo(child: SvgPicture.asset('assets/brand/haswa_icon.svg', height: 44)),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('HaSwa', style: _p(22, FontWeight.w800, ZTheme.accent.value))),
                const SizedBox(width: 48, height: 48, child: NotifBell()),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
              child: GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const ZSearchScreen())),
                  child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: const Color(0xFFDBE5F0))),
                      child: Row(children: [
                        const Icon(Icons.search_rounded, color: Color(0xFF8A97A6)),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(
                                tr('Search lessons, 3D, questions or ask AI\u2026',
                                    'Tafuta masomo, 3D, maswali au uliza AI\u2026'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 14, color: Color(0xFF8A97A6)))),
                        const Icon(Icons.auto_awesome_rounded,
                            size: 20, color: Color(0xFF0B79C7)),
                      ])))),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(tr('Subjects', 'Masomo'),
                      style: _p(24, FontWeight.w800, _ink))),
            ),
            Expanded(child: _body()),
          ]),
        ),
        bottomNavigationBar: const ZingBottomBar(current: 0),
      );
}

// ------------------------------------------------------------ topics

class CatalogSubjectScreen extends StatefulWidget {
  final String k, name;
  const CatalogSubjectScreen({super.key, required this.k, required this.name});
  @override
  State<CatalogSubjectScreen> createState() => _CatSubState();
}

class _CatSubState extends State<CatalogSubjectScreen> {
  List<Map<String, dynamic>> all = [];
  bool loading = true;
  String? err;
  int form = 0;

  @override
  void initState() {
    super.initState();
    LStats.openSubject(widget.k, widget.name);
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get(
        '/api/catalog.php?a=topics&s=${Uri.encodeComponent(widget.k)}');
    if (!mounted) return;
    setState(() {
      loading = false;
      if (d['ok'] == true) {
        all = _list(d['items']);
        err = null;
      } else if (all.isEmpty) {
        err = (d['error'] ??
                tr('Could not load topics. Pull down to retry.',
                    'Imeshindwa kupakia mada. Vuta chini kujaribu tena.'))
            .toString();
      }
    });
  }

  List<Map<String, dynamic>> get _shown => form == 0
      ? all
      : all.where((t) => ((t['form'] as num?)?.toInt() ?? 0) == form).toList();

  Future<void> _filter() async {
    final r = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(tr('Filter by form', 'Chuja kwa kidato'),
                      style: _p(18, FontWeight.w700, _ink)))),
          for (final f in [0, 1, 2, 3, 4])
            ListTile(
              title: Text(
                  f == 0
                      ? tr('All forms', 'Vidato vyote')
                      : tr('Form $f', 'Kidato cha $f'),
                  style: _p(16, FontWeight.w500, _ink)),
              trailing: form == f
                  ? Icon(Icons.check_circle_rounded, color: ZTheme.accent.value)
                  : null,
              onTap: () => Navigator.pop(c, f),
            ),
        ]),
      ),
    );
    if (r != null && mounted) setState(() => form = r);
  }

  void _toast(String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t)));
  }

  void _open(Map<String, dynamic> t) {
    LStats.openTopic(widget.name, (t['id'] as num?)?.toInt() ?? 0);
    final nu = (t['n'] as num?)?.toInt() ?? 0;
    if (nu > 0) {
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => TopicScreen(
              id: (t['id'] as num).toInt(),
              subjectName: widget.name,
              title: '${t['title'] ?? ''}')));
      return;
    }
    final lid = '${t['lesson_id'] ?? ''}';
    final link = '${t['link'] ?? ''}';
    final title = '${t['title'] ?? ''}';
    if (lid.isNotEmpty) {
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) =>
              LessonScreen(subject: _lessonSubject(lid), lessonId: lid)));
    } else if (link.isNotEmpty) {
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => CatalogWebScreen(title: title, url: link)));
    } else {
      _toast(tr('This lesson is coming soon.', 'Somo hili linakuja hivi karibuni.'));
    }
  }

  // Zing lesson ids look like biology-f1-u1-l1; adjust here if the lesson
  // screen expects a different subject key.
  String _lessonSubject(String lid) => lid.split('-').first;

  Widget _card(Map<String, dynamic> t) {
    final f = (t['form'] as num?)?.toInt() ?? 0;
    final d = '${t['descr'] ?? ''}';
    return GestureDetector(
      onTap: () => _open(t),
      child: Container(
        decoration: _cardBox(),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Stack(children: [
            AspectRatio(aspectRatio: 1.7, child: _cover('${t['cover'] ?? ''}')),
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: Color.alphaBlend(ZTheme.accent.value.withAlpha(150), Colors.white),
                    borderRadius:
                        BorderRadius.only(bottomLeft: Radius.circular(14))),
                child: Text(tr('Form $f', 'Kidato $f'),
                    style: _p(12, FontWeight.w600, Colors.white)),
              ),
            ),
          ]),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${t['title']}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _p(15, FontWeight.w700, _ink)),
                if (d.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(d,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _p(12.5, FontWeight.w400, const Color(0xFF3A4350))),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _body() {
    if (loading) {
      return Center(child: CircularProgressIndicator(color: ZTheme.accent.value));
    }
    final data = _shown;
    if (err != null || data.isEmpty) {
      return RefreshIndicator(
        color: ZTheme.accent.value,
        onRefresh: _load,
        child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                      child: Text(
                          err ??
                              (form == 0
                                  ? tr('No topics yet.', 'Bado hakuna mada.')
                                  : tr('No topics for this form yet.',
                                      'Bado hakuna mada kwa kidato hiki.')),
                          textAlign: TextAlign.center,
                          style: _p(15, FontWeight.w500, _mut))))
            ]),
      );
    }
    return RefreshIndicator(
      color: ZTheme.accent.value,
      onRefresh: _load,
      child: GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: .8),
          itemCount: data.length,
          itemBuilder: (c, i) => _card(data[i])),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFFBFCFE),
        appBar: AppBar(
          backgroundColor: Color.alphaBlend(ZTheme.accent.value.withAlpha(150), Colors.white),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          title: Text(widget.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _p(20, FontWeight.w700, Colors.white)),
          actions: [
            GestureDetector(
              onTap: _filter,
              child: Container(
                margin: const EdgeInsets.only(right: 14),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    color: form == 0 ? Colors.white : const Color(0xFFFFE08A),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(Icons.tune_rounded, color: ZTheme.accent.value),
              ),
            ),
          ],
        ),
        body: _body(),
      );
}

// ------------------------------------------------------------ link viewer

class CatalogWebScreen extends StatefulWidget {
  final String title, url;
  const CatalogWebScreen({super.key, required this.title, required this.url});
  @override
  State<CatalogWebScreen> createState() => _CatWebState();
}

class _CatWebState extends State<CatalogWebScreen> {
  late final WebViewController c;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(onPageFinished: (_) {
        if (mounted) setState(() => loading = false);
      }))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: Color.alphaBlend(ZTheme.accent.value.withAlpha(150), Colors.white),
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _p(18, FontWeight.w700, Colors.white)),
        ),
        body: Stack(children: [
          WebViewWidget(controller: c),
          if (loading) Center(child: CircularProgressIndicator(color: ZTheme.accent.value)),
        ]),
      );
}
