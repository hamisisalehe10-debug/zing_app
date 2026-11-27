import 'catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'api.dart';
import 'dashboard.dart';
import 'lang.dart';
import 'widgets.dart';

class _Opt {
  final String key, name, cover, icon;
  final bool ready;
  _Opt(this.key, this.name, this.cover, this.icon, this.ready);
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnbState();
}

class _OnbState extends State<OnboardingScreen> {
  List<_Opt>? opts;
  final Set<String> sel = {};
  String? err;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final a = await Api.get('/api/app.php?a=subjects');
    final c = await Api.get('/api/catalog.php?a=subjects');
    if (!mounted) return;
    final app = parseSubjects(a);
    final cat = (c['ok'] == true && c['items'] is List)
        ? (c['items'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList()
        : <Map<String, dynamic>>[];

    Subject? match(String k) {
      for (final s in app) {
        if (s.key == k) return s;
      }
      if (k.length >= 3) {
        for (final s in app) {
          if (s.key.length >= 3 && (s.key.startsWith(k) || k.startsWith(s.key))) {
            return s;
          }
        }
      }
      return null;
    }

    final l = <_Opt>[];
    final on = <String>{};
    final seen = <String>{};
    if (cat.isNotEmpty) {
      for (final m in cat) {
        final k = '${m['k'] ?? ''}';
        if (k.isEmpty) continue;
        final s = match(k);
        final key = s?.key ?? k;
        if (!seen.add(key)) continue;
        l.add(_Opt(key, '${m['name'] ?? k}', '${m['cover'] ?? ''}',
            s?.icon ?? '', s?.ready ?? true));
        if (s != null && s.on) on.add(key);
      }
    } else {
      for (final s in app) {
        if (!seen.add(s.key)) continue;
        l.add(_Opt(s.key, s.name, '', s.icon, s.ready));
        if (s.on) on.add(s.key);
      }
    }
    setState(() {
      opts = l;
      sel
        ..clear()
        ..addAll(on);
      if (l.isEmpty) {
        err = (a['error'] ?? c['error'] ?? tr('Could not load subjects.', 'Imeshindwa kupakia masomo.'))
            .toString();
      }
    });
  }

  Future<void> _save() async {
    if (sel.isEmpty) {
      setState(() => err = tr('Pick at least one subject.', 'Chagua angalau somo moja.'));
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

  Widget _cover(_Opt o) {
    final fb = Container(
        color: const Color(0xFFEAF7F3),
        alignment: Alignment.center,
        child: o.icon.isNotEmpty
            ? subjectIcon(o.icon)
            : const Icon(Icons.menu_book_rounded, size: 36, color: kEm));
    if (o.cover.isEmpty) return fb;
    return Image.network(o.cover,
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (_, __, ___) => fb,
        loadingBuilder: (c, w, p) =>
            p == null ? w : Container(color: const Color(0xFFEAF2FB)));
  }

  Widget _card(_Opt o) {
    final on = sel.contains(o.key);
    return Raised(
      color: on ? const Color(0xFFEAF7F3) : Colors.white,
      edge: on ? kEm : kLine,
      outline: on ? kEm : kLine,
      onTap: () => setState(() {
        if (on) {
          sel.remove(o.key);
        } else {
          sel.add(o.key);
        }
      }),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AspectRatio(aspectRatio: 1.5, child: _cover(o))),
            if (on)
              const Positioned(
                  top: 6,
                  right: 6,
                  child: CircleAvatar(
                      radius: 12,
                      backgroundColor: kEm,
                      child: Icon(Icons.check, size: 16, color: Colors.white))),
          ]),
          const SizedBox(height: 8),
          Text(o.name, textAlign: TextAlign.center, style: zt(15)),
          if (!o.ready)
            Text(tr('Coming soon', 'Inakuja hivi karibuni'),
                style: zt(12, w: FontWeight.w600, c: const Color(0xFF888888))),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = opts;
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
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        SvgPicture.asset('assets/brand/haswa_icon.svg', height: 48),
                        const SizedBox(width: 10),
                        Text('HaSwa', style: zt(30, w: FontWeight.w900, c: kEm)),
                      ]),
                      const SizedBox(height: 18),
                      Text(tr('What do you want to learn?', 'Unataka kujifunza nini?'),
                          textAlign: TextAlign.center,
                          style: zt(26, w: FontWeight.w900)),
                      const SizedBox(height: 8),
                      Text(
                          tr('Pick one or more subjects. You can change this any time.',
                              'Chagua somo moja au zaidi. Unaweza kubadilisha wakati wowote.'),
                          textAlign: TextAlign.center,
                          style: zt(15,
                              w: FontWeight.w600, c: const Color(0xFF666666))),
                      const SizedBox(height: 16),
                      LayoutBuilder(builder: (c, box) {
                        final w = (box.maxWidth - 12) / 2;
                        return Wrap(spacing: 12, runSpacing: 12, children: [
                          for (final o in l)
                            SizedBox(width: w, child: _card(o)),
                        ]);
                      }),
                      if (err != null) errBox(err!),
                      const SizedBox(height: 16),
                      ZBtn(tr('Save and continue', 'Hifadhi na uendelee'),
                          onTap: busy ? null : _save),
                    ]),
              ),
      ),
    );
  }
}
