import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'bottombar.dart';

const _lgNames = ['Bronze', 'Silver', 'Gold', 'Sapphire', 'Ruby', 'Diamond'];
const _lgCols = [
  Color(0xFFCD7F32), Color(0xFF9AA5B1), Color(0xFFFFC800),
  Color(0xFF1CB0F6), Color(0xFFE5484D), Color(0xFF8B7CFF)
];
const _medals = [Color(0xFFFFC800), Color(0xFFB0B8C0), Color(0xFFD08B4E)];
const _green = Color(0xFF08C49A);
const _ink = Color(0xFF101F35);
const _grey = Color(0xFF8A97A6);

class LeagueScreen extends StatefulWidget {
  const LeagueScreen({super.key});
  @override
  State<LeagueScreen> createState() => _LeagueScreenState();
}

class _LeagueScreenState extends State<LeagueScreen> {
  Map<String, dynamic>? d;
  String? err;
  bool loading = true;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _load();
    _t = Timer.periodic(const Duration(seconds: 20), (_) => _load());
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await Api.get('/api/league.php?a=view');
    if (!mounted) return;
    setState(() {
      loading = false;
      if (r['ok'] == true) {
        d = r;
        err = null;
      } else {
        err = (r['error'] ?? 'Could not load the league.').toString();
      }
    });
  }

  String _left(int secs) {
    final days = secs ~/ 86400;
    if (days >= 1) return days == 1 ? '1 DAY' : '$days DAYS';
    final h = secs ~/ 3600;
    if (h >= 1) return h == 1 ? '1 HOUR' : '$h HOURS';
    final m = secs ~/ 60;
    return '${m < 1 ? 1 : m} MIN';
  }

  Widget _trophy(int i, int cur) {
    final on = i == cur;
    final locked = i > cur;
    final col = locked ? const Color(0xFFD9D9D9) : _lgCols[i];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        Stack(alignment: Alignment.center, children: [
          Icon(Icons.emoji_events_rounded, size: on ? 76 : 54, color: col),
          if (locked) const Icon(Icons.lock_rounded, size: 18, color: Colors.white),
        ]),
        Text(_lgNames[i],
            style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: locked ? const Color(0xFFB5B5B5) : _lgCols[i])),
      ]),
    );
  }

  Widget _zone(String t, IconData ic, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
        child: Row(children: [
          Icon(ic, size: 18, color: c),
          const SizedBox(width: 6),
          Text(t,
              style: GoogleFonts.poppins(
                  fontSize: 14, fontWeight: FontWeight.w900, color: c)),
          const SizedBox(width: 10),
          Expanded(child: Container(height: 2, color: c.withOpacity(.35))),
        ]),
      );

  Widget _row(Map<String, dynamic> r) {
    final rank = (r['rank'] as num).toInt();
    final me = r['me'] == true;
    final uid = (r['uid'] as num).toInt();
    final Widget badge = rank <= 3
        ? CircleAvatar(
            radius: 15,
            backgroundColor: _medals[rank - 1],
            child: Text('$rank',
                style: GoogleFonts.poppins(
                    color: Colors.white, fontWeight: FontWeight.w900)))
        : SizedBox(
            width: 30,
            child: Text('$rank',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    color: _green, fontWeight: FontWeight.w900, fontSize: 17)));
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
          color: me ? const Color(0xFFE8F9F5) : null,
          borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        badge,
        const SizedBox(width: 10),
        _Av(
            uid: uid,
            name: (r['name'] ?? '').toString(),
            photo: r['photo'] == true,
            pv: (r['pv'] as num).toInt(),
            size: 48),
        const SizedBox(width: 12),
        Expanded(
            child: Text((r['name'] ?? '').toString(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                    fontSize: 17, fontWeight: FontWeight.w800, color: _ink))),
        Text('${r['xp']} XP',
            style: GoogleFonts.poppins(
                fontSize: 16, fontWeight: FontWeight.w900, color: _grey)),
      ]),
    );
  }

  Widget _body() {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: _green));
    }
    final dd = d;
    if (dd == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(err ?? 'Could not load the league.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            TextButton(
                onPressed: () {
                  setState(() => loading = true);
                  _load();
                },
                child: const Text('Try again')),
          ]),
        ),
      );
    }
    final cur = (dd['league'] as num).toInt().clamp(0, 5);
    final secs = (dd['secs_left'] as num).toInt();
    final pn = (dd['promote_n'] as num).toInt();
    final dn = (dd['demote_n'] as num).toInt();
    final rows = (dd['rows'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final mine = rows.where((e) => e['me'] == true).toList();
    final items = <Widget>[];
    for (var i = 0; i < rows.length; i++) {
      if (dn > 0 && i == rows.length - dn) {
        items.add(_zone('Demotion zone', Icons.arrow_downward_rounded,
            const Color(0xFFE5484D)));
      }
      items.add(_row(rows[i]));
      if (pn > 0 && i == pn - 1 && i < rows.length - 1) {
        items.add(_zone('Promotion zone', Icons.arrow_upward_rounded, _green));
      }
    }
    return RefreshIndicator(
      color: _green,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 4),
            child: Text('${_lgNames[cur]} League',
                style: GoogleFonts.poppins(
                    fontSize: 28, fontWeight: FontWeight.w900, color: _ink)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Row(children: [
              const Icon(Icons.schedule_rounded, size: 20, color: _grey),
              const SizedBox(width: 6),
              Text(_left(secs),
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.w900, color: _grey)),
            ]),
          ),
          SizedBox(
            height: 112,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [for (var i = 0; i < 6; i++) _trophy(i, cur)],
            ),
          ),
          if (mine.isNotEmpty && (mine.first['xp'] as num).toInt() == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text('Earn XP in lessons to climb the board!',
                  style: GoogleFonts.poppins(
                      fontSize: 15, fontWeight: FontWeight.w800, color: _green)),
            ),
          const SizedBox(height: 8),
          ...items,
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(child: _body()),
        bottomNavigationBar: const ZingBottomBar(current: 2),
      );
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
      required this.size});

  @override
  Widget build(BuildContext context) {
    const pal = [
      Color(0xFF08C49A), Color(0xFFFFB400), Color(0xFFFF6B3D),
      Color(0xFF3D9BFF), Color(0xFF8B7CFF), Color(0xFFE5484D)
    ];
    final t = name.trim();
    final ini = t.isEmpty ? '?' : String.fromCharCode(t.runes.first).toUpperCase();
    final fallback = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        color: pal[uid % pal.length],
        child: Text(ini,
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: size * .45)));
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: photo
            ? Image.network('$baseUrl/api/avatar.php?a=get&u=$uid&v=$pv',
                headers: Api.imgHeaders,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => fallback)
            : fallback,
      ),
    );
  }
}
