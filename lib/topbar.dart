import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'api.dart';
import 'avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'profile.dart';

int _i(dynamic v) => (v as num?)?.toInt() ?? 0;

class Me {
  final String name, joined, avatar, email;
  final int id, pv, xp, streak, charges, max, next, cost, every, lessons, stars, subjects;
  final bool today;
  Me(Map<String, dynamic> d)
      : name = (d['name'] ?? '').toString(),
        joined = (d['joined'] ?? '').toString(),
        avatar = (d['avatar'] ?? '').toString(),
        email = (d['email'] ?? '').toString(),
        id = _i(d['id']),
        pv = _i(d['pv']),
        xp = _i(d['xp']),
        streak = _i(d['streak']),
        charges = _i(d['charges']),
        max = _i(d['max']),
        next = _i(d['next']),
        cost = _i(d['cost']),
        every = _i(d['every']),
        lessons = _i(d['lessons']),
        stars = _i(d['stars']),
        subjects = _i(d['subjects']),
        today = d['today'] == true;
}

String shortSubject(String n) {
  final k = n.toLowerCase();
  const m = {
    'mathematics': 'Math', 'maths': 'Math', 'biology': 'Bio', 'chemistry': 'Chem',
    'physics': 'Phys', 'geography': 'Geo', 'history': 'Hist', 'english': 'Eng',
    'kiswahili': 'Kisw', 'civics': 'Civ', 'commerce': 'Comm',
  };
  for (final e in m.entries) {
    if (k.contains(e.key)) return e.value;
  }
  return n.length <= 4 ? n : n.substring(0, 4);
}

class ChargeIcon extends StatelessWidget {
  final double size;
  final Color color;
  const ChargeIcon({super.key, this.size = 26, this.color = const Color(0xFF08C49A)});
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size * 1.5, size), painter: _ChargePainter(color));
}

class _ChargePainter extends CustomPainter {
  final Color color;
  _ChargePainter(this.color);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Paint()..color = color;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, h * .12, w * .88, h * .76), Radius.circular(h * .22)), p);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(w * .9, h * .36, w * .1, h * .28), Radius.circular(h * .08)), p);
    final bolt = Path()
      ..moveTo(w * .50, h * .20)
      ..lineTo(w * .30, h * .54)
      ..lineTo(w * .43, h * .54)
      ..lineTo(w * .38, h * .80)
      ..lineTo(w * .60, h * .44)
      ..lineTo(w * .46, h * .44)
      ..close();
    c.drawPath(bolt, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class ZingTopBar extends StatefulWidget {
  final String subjectName;
  const ZingTopBar({super.key, required this.subjectName});
  static final ValueNotifier<int> _tick = ValueNotifier(0);
  static void bump() => _tick.value++;
  @override
  State<ZingTopBar> createState() => _TopState();
}

class _TopState extends State<ZingTopBar> {
  Me? me;

  @override
  void initState() {
    super.initState();
    ZingTopBar._tick.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    ZingTopBar._tick.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/me.php');
    if (!mounted || d['error'] != null) return;
    final m = Me(d);
    setState(() => me = m);
    if (m.pv == 0 && m.email.isNotEmpty) {
      final p = await SharedPreferences.getInstance();
      final k = 'gp_${m.id}';
      if (p.getBool(k) != true) {
        await p.setBool(k, true);
        final r = await googlePhoto(m.email);
        if (r.isEmpty && mounted) _load();
      }
    }
  }

  void _profile() {
    final m = me;
    if (m == null) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProfileScreen(me: m)));
  }

  void _chargeInfo() {
    final m = me;
    if (m == null) return;
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ChargeIcon(size: 48),
          const SizedBox(height: 12),
          Text('${m.charges} / ${m.max} charges',
              style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(
              'Starting a lesson uses ${m.cost} charges. One charge comes back every ${(m.every / 60).round()} minutes.'
              '${m.next > 0 ? ' Next one in ${(m.next / 60).ceil()} min.' : ' You are full!'}',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = me;
    final st = GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w900);
    final flame = SizedBox(
      width: 30,
      height: 30,
      child: Lottie.network('$baseUrl/assets/streak.json',
          errorBuilder: (c, e, s) => const Icon(Icons.local_fire_department, color: Color(0xFFFF9600))),
    );
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      GestureDetector(
        onTap: _profile,
        child: ZAvatar(uid: m?.id ?? 0, pv: m?.pv ?? 0, svg: m?.avatar ?? '', size: 44),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
            borderRadius: BorderRadius.circular(12)),
        child: Text(shortSubject(widget.subjectName), style: st),
      ),
      Row(children: [
(m?.today ?? true) ? flame : const Icon(Icons.local_fire_department, size: 30, color: Color(0xFFAFAFAF)),
        Text('${m?.streak ?? 0}',
            style: st.copyWith(color: (m?.today ?? true) ? const Color(0xFFFF9600) : const Color(0xFFAFAFAF))),
      ]),
      GestureDetector(
        onTap: _chargeInfo,
        child: Row(children: [
          const ChargeIcon(size: 24),
          const SizedBox(width: 4),
          Text('${m?.charges ?? 0}', style: st.copyWith(color: const Color(0xFF08C49A))),
        ]),
      ),
    ]);
  }
}
