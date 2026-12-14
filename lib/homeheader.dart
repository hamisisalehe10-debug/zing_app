import 'search.dart';
import 'package:flutter/material.dart';
import 'zingbanner.dart';
import 'api.dart';
import 'avatar.dart';
import 'books.dart';
import 'lang.dart';
import 'updater.dart';
import 'inbox.dart';
import 'profile.dart';
import 'topbar.dart';
import 'zingword.dart';

class HomeHeader extends StatefulWidget {
  const HomeHeader({super.key});
  @override
  State<HomeHeader> createState() => _HomeHeaderState();
}

class _HomeHeaderState extends State<HomeHeader> {
  Me? me;

  @override
  void initState() {
    super.initState();
    Lang.load();
    WidgetsBinding.instance.addPostFrameCallback((_) => Updater.check(context));
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/me.php');
    if (!mounted || d['error'] != null) return;
    setState(() => me = Me(d));
  }

  Future<void> _open() async {
    final m = me;
    if (m == null) return;
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ProfileScreen(me: m)));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final m = me;
    return SizedBox(
      width: MediaQuery.of(context).size.width,
      height: 116,
      child: Stack(children: [
        const Align(
            alignment: Alignment.topCenter,
            child: Padding(padding: EdgeInsets.only(top: 6), child: ZingBanner())),
        Align(
          alignment: Alignment.topLeft,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            GestureDetector(
              onTap: _open,
              child: ZAvatar(
                  uid: m?.id ?? 0, pv: m?.pv ?? 0, svg: m?.avatar ?? '', size: 46),
            ),
            const SizedBox(height: 8),
            const BooksButton(),
          ]),
        ),
        Align(
          alignment: Alignment.topRight,
          child: Padding(
            padding: const EdgeInsets.only(top: 12, right: 52),
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ZSearchScreen())),
              child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  color: Colors.transparent,
                  child: const Icon(Icons.search_rounded,
                      size: 28, color: Color(0xFF0B79C7))),
            ),
          ),
        ),
        const Align(alignment: Alignment.topRight, child: NotifBell()),
      ]),
    );
  }
}
