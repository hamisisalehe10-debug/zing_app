import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'api.dart';
import 'bottombar.dart';
import 'lang.dart';
import 'lesson.dart';

const Color _navy = Color(0xFF101F35);
const Color _purple = Color(0xFFA560E8);
const Color _line = Color(0xFFE5E5E5);
const Color _grey = Color(0xFF777777);
const Map<String, String> _imgHeaders = {
  'User-Agent': 'Zing-ZA/1.0 (https://zingapp.alwaysdata.net)'
};

TextStyle _t(double s,
        {FontWeight w = FontWeight.w600, Color c = _navy, double? h}) =>
    TextStyle(fontSize: s, fontWeight: w, color: c, height: h);

String _s(dynamic x) => (x ?? '').toString();
List<Map> _l(dynamic v) => v is List ? v.whereType<Map>().toList() : <Map>[];

IconData _icon(String k) {
  switch (k) {
    case 'zing':
      return Icons.menu_book_rounded;
    case 'wiki':
      return Icons.language_rounded;
    case 'commons':
      return Icons.photo_library_rounded;
    case 'ddg':
      return Icons.search_rounded;
    case 'ai':
      return Icons.auto_awesome_rounded;
    default:
      return Icons.help_outline_rounded;
  }
}

Color _color(String k) {
  switch (k) {
    case 'zing':
      return const Color(0xFF08C49A);
    case 'wiki':
      return const Color(0xFF1CB0F6);
    case 'commons':
      return const Color(0xFFFFB020);
    case 'ddg':
      return const Color(0xFFE5484D);
    case 'ai':
      return _purple;
    default:
      return _grey;
  }
}

String _label(String k) {
  switch (k) {
    case 'zing':
      return tr('From your Zing lesson', 'Kutoka somo la Zing');
    case 'wiki':
      return 'Wikipedia';
    case 'ddg':
      return 'DuckDuckGo';
    case 'ai':
      return tr('ZA answer', 'Jibu la ZA');
    default:
      return 'ZA';
  }
}

class _Msg {
  final bool me;
  final String text;
  final Map? data;
  final GlobalKey key = GlobalKey();
  _Msg.me(this.text)
      : me = true,
        data = null;
  _Msg.answer(Map d)
      : me = false,
        text = '',
        data = d;
  _Msg.err(this.text)
      : me = false,
        data = null;
}

class ZaScreen extends StatefulWidget {
  const ZaScreen({super.key});
  @override
  State<ZaScreen> createState() => _ZaState();
}

class _ZaState extends State<ZaScreen> {
  final ctl = TextEditingController();
  final sc = ScrollController();
  final List<_Msg> msgs = [];
  bool busy = false;
  int step = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    ctl.dispose();
    sc.dispose();
    super.dispose();
  }

  void _toEnd({GlobalKey? to}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = to?.currentContext;
      if (c != null) {
        Scrollable.ensureVisible(c,
            duration: const Duration(milliseconds: 300), alignment: 0.0);
        return;
      }
      if (sc.hasClients) {
        sc.animateTo(sc.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut);
      }
    });
  }

  Future<void> _ask([String? preset]) async {
    final q = (preset ?? ctl.text).trim();
    if (q.length < 2 || busy) return;
    ctl.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      msgs.add(_Msg.me(q));
      busy = true;
      step = 0;
    });
    _toEnd();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (_) {
      if (mounted && step < 4) setState(() => step++);
    });
    Map d;
    try {
      d = await Api.post('/api/za.php', {'q': q});
    } catch (_) {
      d = {};
    }
    _timer?.cancel();
    if (!mounted) return;
    _Msg m;
    if (d['ok'] == true) {
      m = _Msg.answer(d);
    } else {
      final e = _s(d['error']);
      m = _Msg.err(e.isNotEmpty
          ? e
          : tr('I could not reach ZA. Check your internet and try again.',
              'Sikuweza kufikia ZA. Angalia intaneti kisha jaribu tena.'));
    }
    setState(() {
      busy = false;
      msgs.add(m);
    });
    _toEnd(to: m.data != null ? m.key : null);
  }

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: _purple, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('ZA', style: _t(24, w: FontWeight.w900)),
            Text(tr('Zing AI helper', 'Msaidizi wa Zing AI'),
                style: _t(13, c: _grey)),
          ])),
          if (msgs.isNotEmpty)
            IconButton(
                tooltip: tr('New chat', 'Mazungumzo mapya'),
                onPressed: busy ? null : () => setState(() => msgs.clear()),
                icon: const Icon(Icons.refresh_rounded, color: _grey)),
        ]),
      );

  Widget _empty() {
    final ex = [
      'What is photosynthesis?',
      'Seli ni nini?',
      'What is an atom?',
      'Eleza mzunguko wa damu',
    ];
    return ListView(
        padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
        children: [
          Center(
              child: Container(
            width: 86,
            height: 86,
            decoration: BoxDecoration(
                color: const Color(0xFFF3E9FD),
                borderRadius: BorderRadius.circular(28)),
            child: const Icon(Icons.auto_awesome_rounded,
                color: _purple, size: 46),
          )),
          const SizedBox(height: 18),
          Text(tr('Ask me about your lessons', 'Niulize kuhusu masomo yako'),
              textAlign: TextAlign.center, style: _t(22, w: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(
              tr('I search your Zing lessons first, then Wikipedia and the web. You can ask in English or Kiswahili.',
                  'Natafuta kwanza kwenye masomo yako ya Zing, kisha Wikipedia na mtandao. Unaweza kuuliza kwa Kiingereza au Kiswahili.'),
              textAlign: TextAlign.center,
              style: _t(14.5, c: _grey, h: 1.4)),
          const SizedBox(height: 22),
          Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in ex)
                  GestureDetector(
                    onTap: () => _ask(e),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: _line, width: 2),
                          borderRadius: BorderRadius.circular(18)),
                      child: Text(e, style: _t(14, w: FontWeight.w700)),
                    ),
                  ),
              ]),
        ]);
  }

  Widget _thinking() {
    final steps = [
      tr('Understanding your question…', 'Naelewa swali lako…'),
      tr('Searching Zing lessons…', 'Natafuta kwenye masomo ya Zing…'),
      tr('Reading Wikipedia…', 'Nasoma Wikipedia…'),
      tr('Finding pictures…', 'Natafuta picha…'),
      tr('Writing your answer…', 'Naandika jibu lako…'),
    ];
    return Container(
      margin: const EdgeInsets.only(top: 6, bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: const Color(0xFFF8F4FE),
          borderRadius: BorderRadius.circular(16)),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 250),
        alignment: Alignment.topLeft,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i <= step && i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                i < step
                    ? const Icon(Icons.check_circle_rounded,
                        color: Color(0xFF08C49A), size: 18)
                    : const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: _purple)),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(steps[i],
                        style: _t(14.5,
                            w: i < step ? FontWeight.w600 : FontWeight.w800,
                            c: i < step ? _grey : _navy))),
              ]),
            ),
        ]),
      ),
    );
  }

  Widget _bubbleMe(String t) => Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(top: 10, bottom: 8, left: 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          decoration: BoxDecoration(
              color: _purple, borderRadius: BorderRadius.circular(18)),
          child: Text(t, style: _t(15.5, w: FontWeight.w700, c: Colors.white)),
        ),
      );

  Widget _bubbleErr(String t) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFFFFF0F0),
            borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFE5484D)),
          const SizedBox(width: 10),
          Expanded(child: Text(t, style: _t(14.5, h: 1.35))),
        ]),
      );

  Widget _input() => Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
        decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _line, width: 1))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: TextField(
                controller: ctl,
                enabled: !busy,
                minLines: 1,
                maxLines: 3,
                maxLength: 300,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _ask(),
                style: _t(15.5),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: tr('Ask ZA a question…', 'Muulize ZA swali…'),
                  hintStyle: _t(15, c: _grey),
                  filled: true,
                  fillColor: const Color(0xFFF5F5F5),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: busy ? null : () => _ask(),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                    color: busy ? const Color(0xFFD9C3F3) : _purple,
                    shape: BoxShape.circle),
                child: const Icon(Icons.arrow_upward_rounded,
                    color: Colors.white, size: 26),
              ),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
              tr('ZA is an AI and can make mistakes. Please research to be sure.',
                  'ZA ni AI na inaweza kukosea. Tafadhali tafiti ili uhakikishe.'),
              textAlign: TextAlign.center,
              style: _t(11.5, c: _grey)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom > 0;
    final items = <Widget>[];
    for (final m in msgs) {
      if (m.me) {
        items.add(_bubbleMe(m.text));
      } else if (m.data != null) {
        items.add(Container(key: m.key, child: _Answer(m.data!)));
      } else {
        items.add(_bubbleErr(m.text));
      }
    }
    if (busy) items.add(_thinking());
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          _header(),
          Expanded(
              child: msgs.isEmpty && !busy
                  ? _empty()
                  : ListView(
                      controller: sc,
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                      children: items)),
          _input(),
        ]),
      ),
      bottomNavigationBar: kb ? null : const ZingBottomBar(current: 4),
    );
  }
}

// ---------- one answer ----------
class _Answer extends StatelessWidget {
  final Map d;
  const _Answer(this.d);

  void _openLesson(BuildContext c, String sub, String id) {
    if (sub.isEmpty || id.isEmpty) return;
    Navigator.of(c).push(MaterialPageRoute<void>(
        builder: (_) => LessonScreen(subject: sub, lessonId: id)));
  }

  String _subjectOf(String id) {
    for (final l in _l(d['lessons'])) {
      if (_s(l['id']) == id) return _s(l['subject']);
    }
    return '';
  }

  void _srcTap(BuildContext c, Map s) {
    final lesson = _s(s['lesson']), sub = _s(s['subject']), url = _s(s['url']);
    if (lesson.isNotEmpty && sub.isNotEmpty) {
      _openLesson(c, sub, lesson);
    } else if (url.isNotEmpty) {
      Clipboard.setData(ClipboardData(text: url));
      ScaffoldMessenger.of(c).showSnackBar(SnackBar(
          content: Text(tr('Link copied: ', 'Kiungo kimenakiliwa: ') + url)));
    }
  }

  Widget _card({required Widget child, Color? bg}) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: bg ?? Colors.white,
            border: Border.all(color: _line, width: 2),
            borderRadius: BorderRadius.circular(16)),
        child: child,
      );

  Widget _partCard(Map p) {
    final k = _s(p['kind']);
    return _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(_icon(k), size: 18, color: _color(k)),
        const SizedBox(width: 6),
        Text(_label(k),
            style: _t(12.5, w: FontWeight.w800, c: _color(k))),
      ]),
      const SizedBox(height: 8),
      Text(_s(p['text']), style: _t(15.5, h: 1.45)),
    ]));
  }

  Widget _diagram(BuildContext c) {
    final dg = d['diagram'];
    if (dg is! Map || _s(dg['svg']).isEmpty) return const SizedBox.shrink();
    final id = _s(dg['lesson']);
    final sub = _subjectOf(id);
    return _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.schema_rounded, size: 18, color: Color(0xFF08C49A)),
        const SizedBox(width: 6),
        Expanded(
            child: Text(_s(dg['title']),
                style: _t(14, w: FontWeight.w800),
                maxLines: 2,
                overflow: TextOverflow.ellipsis)),
      ]),
      const SizedBox(height: 10),
      SizedBox(
          height: 210,
          width: double.infinity,
          child: SvgPicture.string(_s(dg['svg']), fit: BoxFit.contain)),
      if (sub.isNotEmpty) ...[
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _openLesson(c, sub, id),
            icon: const Icon(Icons.menu_book_rounded, size: 20),
            label: Text(tr('Open lesson', 'Fungua somo'),
                style: _t(15, w: FontWeight.w900, c: Colors.white)),
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF08C49A),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14))),
          ),
        ),
      ],
    ]));
  }

  Widget _images(BuildContext c) {
    final imgs = _l(d['images']);
    if (imgs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.photo_library_rounded,
              size: 18, color: Color(0xFFFFB020)),
          const SizedBox(width: 6),
          Text(tr('Pictures', 'Picha'), style: _t(13, w: FontWeight.w800)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  tr('Tap a picture for credit and license',
                      'Gusa picha kuona mwandishi na leseni'),
                  style: _t(11.5, c: _grey),
                  overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: imgs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (ctx, i) {
              final m = imgs[i];
              final w = (m['w'] is num) ? (m['w'] as num) : 500;
              final h = (m['h'] is num && (m['h'] as num) > 0)
                  ? (m['h'] as num)
                  : 375;
              final ar = (w / h).clamp(0.7, 1.7).toDouble();
              return GestureDetector(
                onTap: () => Navigator.of(ctx).push(MaterialPageRoute<void>(
                    fullscreenDialog: true,
                    builder: (_) => _Viewer(imgs, i))),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(_s(m['src']),
                      headers: _imgHeaders,
                      height: 120,
                      width: 120 * ar,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                          width: 120,
                          height: 120,
                          color: const Color(0xFFF0F0F0),
                          child: const Icon(Icons.broken_image_outlined,
                              color: _grey)),
                      loadingBuilder: (_, child, p) => p == null
                          ? child
                          : Container(
                              width: 120,
                              height: 120,
                              color: const Color(0xFFF0F0F0))),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }

  Widget _lessons(BuildContext c) {
    final ls = _l(d['lessons']).where((l) => _s(l['subject']).isNotEmpty).toList();
    if (ls.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Related lessons', 'Masomo yanayohusiana'),
            style: _t(13, w: FontWeight.w800)),
        const SizedBox(height: 6),
        for (final l in ls)
          GestureDetector(
            onTap: () => _openLesson(c, _s(l['subject']), _s(l['id'])),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: l['strong'] == true
                      ? const Color(0xFFE6F8F2)
                      : Colors.white,
                  border: Border.all(
                      color: l['strong'] == true
                          ? const Color(0xFF08C49A)
                          : _line,
                      width: 2),
                  borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const Icon(Icons.menu_book_rounded,
                    color: Color(0xFF08C49A), size: 22),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(_s(l['title']),
                          style: _t(14.5, w: FontWeight.w800),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      if (_s(l['subjectName']).isNotEmpty)
                        Text(_s(l['subjectName']),
                            style: _t(12, c: _grey)),
                    ])),
                const Icon(Icons.chevron_right_rounded, color: _grey),
              ]),
            ),
          ),
      ]),
    );
  }

  Widget _sources(BuildContext c) {
    final ss = _l(d['sources']);
    if (ss.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Sources', 'Vyanzo'), style: _t(13, w: FontWeight.w800)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in ss)
            GestureDetector(
              onTap: () => _srcTap(c, s),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 230),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                    color: _color(_s(s['kind'])).withOpacity(0.10),
                    borderRadius: BorderRadius.circular(16)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_icon(_s(s['kind'])),
                      size: 16, color: _color(_s(s['kind']))),
                  const SizedBox(width: 6),
                  Flexible(
                      child: Text(_s(s['name']),
                          style: _t(12.5, w: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis)),
                ]),
              ),
            ),
        ]),
      ]),
    );
  }

  Widget _trace(BuildContext c) {
    final tr0 = d['trace'];
    if (tr0 is! List || tr0.isEmpty) return const SizedBox.shrink();
    final ms = d['ms'] is num ? ((d['ms'] as num) / 1000).toStringAsFixed(1) : '';
    return Theme(
      data: Theme.of(c).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Text(
            tr('How ZA found this', 'ZA ilivyopata jibu hili') +
                (ms.isEmpty ? '' : '  ·  ${ms}s'),
            style: _t(12.5, w: FontWeight.w700, c: _grey)),
        children: [
          for (final x in tr0)
            Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_rounded,
                              size: 15, color: Color(0xFF08C49A)),
                          const SizedBox(width: 6),
                          Expanded(
                              child:
                                  Text(_s(x), style: _t(12.5, c: _grey))),
                        ]))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final parts = _l(d['parts']);
    final evidence = _l(d['evidence']);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final p in parts) _partCard(p),
      if (_s(d['mode']) == 'ai' && evidence.isNotEmpty)
        Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(tr('What ZA read', 'Kilichosomwa na ZA'),
                style: _t(12.5, w: FontWeight.w700, c: _grey)),
            children: [for (final e in evidence) _partCard(e)],
          ),
        ),
      _diagram(context),
      _images(context),
      _lessons(context),
      _sources(context),
      _trace(context),
      const Divider(height: 18, color: _line),
    ]);
  }
}

// ---------- full-screen picture viewer ----------
class _Viewer extends StatefulWidget {
  final List<Map> imgs;
  final int start;
  const _Viewer(this.imgs, this.start);
  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final PageController pc = PageController(initialPage: widget.start);
  late int idx = widget.start;

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.imgs[idx];
    final credit = _s(m['credit']), lic = _s(m['license']);
    final line = [credit, lic].where((e) => e.isNotEmpty).join('  ·  ');
    final page = _s(m['page']);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PageView.builder(
          controller: pc,
          itemCount: widget.imgs.length,
          onPageChanged: (i) => setState(() => idx = i),
          itemBuilder: (_, i) => InteractiveViewer(
            minScale: 1,
            maxScale: 5,
            child: Center(
              child: Image.network(_s(widget.imgs[i]['src']),
                  headers: _imgHeaders,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image_outlined,
                      color: Colors.white54,
                      size: 60),
                  loadingBuilder: (_, child, p) => p == null
                      ? child
                      : const CircularProgressIndicator(color: Colors.white)),
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(children: [
              IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white, size: 30)),
              const Spacer(),
              Text('${idx + 1} / ${widget.imgs.length}',
                  style: _t(14, c: Colors.white70)),
              const SizedBox(width: 12),
            ]),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: EdgeInsets.fromLTRB(
                18, 30, 18, 16 + MediaQuery.of(context).padding.bottom),
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xDD000000)])),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_s(m['title']),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _t(16, w: FontWeight.w800, c: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                      line.isEmpty
                          ? tr('Source: Wikimedia', 'Chanzo: Wikimedia')
                          : tr('Credit: ', 'Mwandishi: ') + line,
                      style: _t(12.5, c: Colors.white70)),
                  if (page.isNotEmpty)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          alignment: Alignment.centerLeft),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: page));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text(tr('Link copied', 'Kiungo kimenakiliwa'))));
                      },
                      icon: const Icon(Icons.link_rounded,
                          size: 18, color: Colors.white70),
                      label: Text(tr('Copy source link', 'Nakili kiungo cha chanzo'),
                          style: _t(12.5, c: Colors.white70)),
                    ),
                ]),
          ),
        ),
      ]),
    );
  }
}
