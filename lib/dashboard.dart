import 'search.dart';
import 'stats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';
import 'api.dart';
import 'notif.dart';
import 'gate.dart';
import 'onboarding.dart';
import 'svganim.dart';
import 'bottombar.dart';
import 'subject.dart';
import 'zingword.dart';
import 'homeheader.dart';
import 'lang.dart';
import 'heroslider.dart';
import 'widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashState();
}

class _DashState extends State<DashboardScreen> {
  Map<String, dynamic>? d;
  String? err;

  @override
  void initState() {
    super.initState();
    Notif.start();
    _load();
  }

  void _toGate() => Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const Gate()), (_) => false);

  Future<void> _load() async {
    final r = await Api.get('/api/app.php?a=dashboard');
    if (!mounted) return;
    if (r['ok'] == true) {
      setState(() {
        d = r;
        err = null;
      });
    } else if ((r['error'] ?? '').toString().contains('Not logged')) {
      _toGate();
    } else {
      setState(() => err = (r['error'] ?? 'Could not load your dashboard.').toString());
    }
  }

  Widget _card(Map<String, dynamic> s) {
    final acc = (s['acc'] is num) ? (s['acc'] as num).toInt() : 0;
    final tried = s['tried'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Raised(
        color: Colors.white,
        edge: kLine,
        outline: kLine,
        depth: 5,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => SubjectScreen(
                subjectKey: (s['key'] ?? '').toString(),
                name: (s['name'] ?? '').toString()))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: Stack(children: [
              AnimSvg(svg: (s['cover'] ?? '').toString(), maxWidth: double.infinity),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Text((s['tag'] ?? '').toString(),
                      style: zt(12, w: FontWeight.w800)),
                ),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text((s['name'] ?? '').toString(), style: zt(18, w: FontWeight.w900)),
              const SizedBox(height: 4),
              Text('Practice questions based on the TIE curriculum.',
                  style: zt(14, w: FontWeight.w600, c: const Color(0xFF666666))),
              const SizedBox(height: 10),
              Container(
                height: 8,
                decoration: BoxDecoration(
                    color: kLine, borderRadius: BorderRadius.circular(6)),
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: acc.clamp(0, 100) / 100,
                  child: Container(
                      decoration: BoxDecoration(
                          color: ZTheme.accent.value, borderRadius: BorderRadius.circular(6))),
                ),
              ),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(tried ? '$acc% correct' : 'Not started',
                    style: zt(13, w: FontWeight.w700, c: const Color(0xFF888888))),
                Text('Open \u203a', style: zt(13, w: FontWeight.w800, c: kEmd)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _body(Map<String, dynamic> m) {
    final name = (m['name'] ?? '').toString().trim();
    final first = name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;
    final streak = (m['streak'] is num) ? (m['streak'] as num).toInt() : 0;
    final subs = (m['subjects'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(padding: const EdgeInsets.all(16), children: [
          const HomeHeader(),
          const SizedBox(height: 8),
          Builder(
              builder: (c) => GestureDetector(
                  onTap: () => Navigator.of(c).push(MaterialPageRoute<void>(
                      builder: (_) => const ZSearchScreen())),
                  child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: const Color(0xFFDBE5F0))),
                      child: Row(children: [
                        const Icon(Icons.search_rounded,
                            color: Color(0xFF8A97A6)),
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
          const SizedBox(height: 10),
          const HeroSlider(),
          const SizedBox(height: 10),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Lottie.asset('assets/streak.json',
                width: 34, height: 34, errorBuilder: (c, e, s) => const SizedBox()),
            const SizedBox(width: 4),
            Text(tr('$streak day streak', 'Mfululizo wa siku $streak'), style: zt(16, w: FontWeight.w900)),
          ]),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: kLine, width: 2),
                borderRadius: BorderRadius.circular(16)),
            child: Text(
                first.isEmpty
                    ? 'Hi! Ready to learn today?'
                    : 'Hi, $first! Ready to learn today?',
                textAlign: TextAlign.center,
                style: zt(20, w: FontWeight.w700, c: const Color(0xFF3C3C3C))),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 26, 0, 12),
            child: Text('My subjects',
                textAlign: TextAlign.center, style: zt(22, w: FontWeight.w900)),
          ),
          for (final s in subs) _card(s),
          const SizedBox(height: 4),
          ZBtn('Add or change subjects',
              kind: 'ghost',
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OnboardingScreen()))),
          const SizedBox(height: 12),
          ZBtn('Log out', kind: 'ghost', onTap: () async {
            await Api.post('/api/auth.php', {'action': 'logout'});
            if (!mounted) return;
            _toGate();
          }),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = d;
    Widget body;
    if (m != null) {
      body = _body(m);
    } else if (err != null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            errBox(err!),
            ZBtn('Try again', kind: 'ghost', small: true, onTap: _load),
          ]),
        ),
      );
    } else {
      body = const Center(child: CircularProgressIndicator());
    }
    return Scaffold(
      bottomNavigationBar: const ZingBottomBar(current: 2),backgroundColor: Colors.white, body: SafeArea(child: body));
  }
}
