import 'stats.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'lesson.dart';
import 'topbar.dart';
import 'bottombar.dart';

TextStyle _st(double s, {FontWeight w = FontWeight.w700, Color c = const Color(0xFF3C3C3C)}) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

class SubjectScreen extends StatefulWidget {
  final String subjectKey, name;
  const SubjectScreen({super.key, required this.subjectKey, required this.name});
  @override
  State<SubjectScreen> createState() => _SubjectState();
}

class _SubjectState extends State<SubjectScreen> {
  static const _fn = ['Form One', 'Form Two', 'Form Three', 'Form Four'];
  static const _cl = [
    [0xFF08C49A, 0xFF059B78],
    [0xFFB36BFF, 0xFF8A45D6],
    [0xFF2DA8E8, 0xFF1B82BB],
    [0xFFFF9A2E, 0xFFD97A10],
  ];
  static const _off = [0.0, -36.0, -60.0, -36.0, 0.0, 36.0, 60.0, 36.0];
  int f = 1;
  bool loading = true;
  String err = '';
  Map<String, dynamic>? data;

  @override
  void initState() {
    super.initState();
    LStats.openSubject(widget.subjectKey, widget.name);
    _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) setState(() { loading = true; err = ''; });
    final d = await Api.get('/api/path.php?s=${Uri.encodeComponent(widget.subjectKey)}&f=$f');
    if (!mounted) return;
    setState(() {
      loading = false;
      if (d['error'] != null) {
        err = d['error'].toString();
        data = null;
      } else {
        err = '';
        data = d;
      }
    });
  }

  Future<void> _open(String id) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => LessonScreen(subject: widget.subjectKey, lessonId: id)));
    if (mounted) { _load(quiet: true); ZingTopBar.bump(); }
  }

  Widget _row(Map<String, dynamic> l, int ri, Color c1) {
    final st = l['state'].toString(), id = l['id'].toString();
    Color bg = const Color(0xFFE5E5E5), fg = const Color(0xFFAFAFAF);
    IconData ic = Icons.star_rounded;
    if (st == 'done') { bg = c1; ic = Icons.check_rounded; fg = Colors.white; }
    else if (st == 'current') { bg = c1; ic = Icons.menu_book_rounded; fg = Colors.white; }
    else if (st == 'open') { bg = const Color(0xFFFFB020); ic = Icons.menu_book_rounded; fg = Colors.white; }
    final can = st != 'locked' && id.isNotEmpty;
    final hsl = HSLColor.fromColor(bg);
    final shade = hsl.withLightness((hsl.lightness - .12).clamp(0.0, 1.0).toDouble()).toColor();
    final stars = (l['stars'] as num?)?.toInt() ?? 0;
    return Center(
      child: Transform.translate(
        offset: Offset(_off[ri % 8], 0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(children: [
            GestureDetector(
              onTap: can ? () => _open(id) : null,
              child: Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle, boxShadow: [BoxShadow(color: shade, offset: const Offset(0, 6))]),
                child: Icon(ic, color: fg, size: 38),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(width: 170, child: Text(l['title'].toString(), textAlign: TextAlign.center, style: _st(15, w: FontWeight.w800))),
            if (st == 'done')
              Row(mainAxisSize: MainAxisSize.min, children: [
                for (var k = 1; k <= 3; k++)
                  Icon(Icons.star_rounded, size: 16, color: k <= stars ? const Color(0xFFFFC800) : const Color(0xFFE5E5E5)),
              ]),
          ]),
        ),
      ),
    );
  }

  List<Widget> _units(Color c1, Color c2) {
    final units = data!['units'] as List;
    final w = <Widget>[];
    for (var ui = 0; ui < units.length; ui++) {
      final u = Map<String, dynamic>.from(units[ui] as Map);
      final title = u['title'].toString();
      if (ui == 0) {
        w.add(Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: c1, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: c2, offset: const Offset(0, 5))]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('SECTION $f \u00b7 ${_fn[f - 1].toUpperCase()}, UNIT 1', style: _st(12, w: FontWeight.w800, c: Colors.white70)),
            Text(title, style: _st(22, w: FontWeight.w900, c: Colors.white)),
          ]),
        ));
      } else {
        w.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
          child: Text('Unit ${ui + 1}: $title', textAlign: TextAlign.center, style: _st(16, w: FontWeight.w900, c: const Color(0xFF777777))),
        ));
      }
      final ls = u['lessons'] as List;
      for (var ri = 0; ri < ls.length; ri++) {
        w.add(_row(Map<String, dynamic>.from(ls[ri] as Map), ri, c1));
      }
      w.add(const Padding(
        padding: EdgeInsets.symmetric(vertical: 10),
        child: Icon(Icons.inventory_2_rounded, size: 44, color: Color(0xFFFFB020)),
      ));
    }
    w.add(const SizedBox(height: 40));
    return w;
  }

  @override
  Widget build(BuildContext context) {
    final c1 = Color(_cl[f - 1][0]), c2 = Color(_cl[f - 1][1]);
    Widget content;
    if (loading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (err.isNotEmpty || data == null) {
      content = Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(err.isEmpty ? 'Could not load lessons.' : err, textAlign: TextAlign.center, style: _st(16)),
          const SizedBox(height: 12),
          ElevatedButton(onPressed: _load, child: const Text('Retry')),
        ]),
      );
    } else {
      content = ListView(children: _units(c1, c2));
    }
    return Scaffold(
      bottomNavigationBar: const ZingBottomBar(current: 2),
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 24)),
              Expanded(child: ZingTopBar(subjectName: widget.name)),
            ]),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (var n = 1; n <= 4; n++)
                  GestureDetector(
                    onTap: () {
                      if (f == n) return;
                      f = n;
                      _load();
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8, top: 4, bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: f == n ? Color(_cl[n - 1][0]) : Colors.white,
                        border: Border.all(color: f == n ? Color(_cl[n - 1][0]) : const Color(0xFFE5E5E5), width: 2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(_fn[n - 1], style: _st(14, w: FontWeight.w800, c: f == n ? Colors.white : const Color(0xFF777777))),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: content),
        ]),
      ),
    );
  }
}
