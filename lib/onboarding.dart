import 'catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'api.dart';
import 'dashboard.dart';
import 'widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnbState();
}

class _OnbState extends State<OnboardingScreen> {
  List<Subject>? subs;
  final Set<String> sel = {};
  String? err;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/app.php?a=subjects');
    if (!mounted) return;
    final l = parseSubjects(d);
    setState(() {
      subs = l;
      sel
        ..clear()
        ..addAll(l.where((s) => s.on).map((s) => s.key));
      if (l.isEmpty && d['error'] != null) err = d['error'].toString();
    });
  }

  Future<void> _save() async {
    if (sel.isEmpty) {
      setState(() => err = 'Pick at least one subject.');
      return;
    }
    setState(() {
      err = null;
      busy = true;
    });
    final d = await Api.post('/api/subjects.php', {'subjects': sel.toList()});
    if (!mounted) return;
    if (d['ok'] == true) {
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const CatalogHomeScreen()),
          (_) => false);
    } else {
      setState(() {
        err = (d['error'] ?? 'Error').toString();
        busy = false;
      });
    }
  }

  Widget _card(Subject s) {
    final on = sel.contains(s.key);
    return Raised(
      color: on ? const Color(0xFFEAF7F3) : Colors.white,
      edge: on ? kEm : kLine,
      outline: on ? kEm : kLine,
      onTap: () => setState(() {
        if (on) {
          sel.remove(s.key);
        } else {
          sel.add(s.key);
        }
      }),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          subjectIcon(s.icon),
          const SizedBox(height: 8),
          Text(s.name, textAlign: TextAlign.center, style: zt(16)),
          if (!s.ready)
            Text('Coming soon',
                style: zt(12, w: FontWeight.w600, c: const Color(0xFF888888))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = subs;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: l == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                          child: SvgPicture.asset('assets/zingo-logo.svg',
                              height: 44)),
                      const SizedBox(height: 18),
                      Text('What do you want to learn?',
                          textAlign: TextAlign.center,
                          style: zt(26, w: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text('Pick one or more subjects. You can change this any time.',
                          textAlign: TextAlign.center,
                          style: zt(16,
                              w: FontWeight.w600, c: const Color(0xFF666666))),
                      const SizedBox(height: 16),
                      LayoutBuilder(builder: (c, box) {
                        final w = (box.maxWidth - 12) / 2;
                        return Wrap(spacing: 12, runSpacing: 12, children: [
                          for (final s in l)
                            SizedBox(width: w, child: _card(s)),
                        ]);
                      }),
                      if (err != null) errBox(err!),
                      const SizedBox(height: 16),
                      ZBtn('Save and continue', onTap: busy ? null : _save),
                    ]),
              ),
      ),
    );
  }
}
