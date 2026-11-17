import 'package:flutter/material.dart';
import 'api.dart';
import 'avatar.dart';
import 'profile.dart';
import 'topbar.dart';
import 'zingword.dart';
import 'unitdone.dart';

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
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ProfileScreen(me: m)));
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final m = me;
    return SizedBox(
      width: MediaQuery.of(context).size.width,
      height: 66,
      child: Stack(alignment: Alignment.center, children: [
        GestureDetector(onLongPress: () => previewUnitComplete(context), child: const ZingWord()),
        Align(
          alignment: Alignment.centerLeft,
          child: GestureDetector(
            onTap: _open,
            child: ZAvatar(uid: m?.id ?? 0, pv: m?.pv ?? 0, svg: m?.avatar ?? '', size: 46),
          ),
        ),
      ]),
    );
  }
}
