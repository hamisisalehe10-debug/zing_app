import 'stats.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'avatar.dart';
import 'social.dart';
import 'userprofile.dart';

class FindScreen extends StatefulWidget {
  const FindScreen({super.key});
  @override
  State<FindScreen> createState() => _FindState();
}

class _FindState extends State<FindScreen> {
  final ctl = TextEditingController();
  Timer? deb;
  List<Map<String, dynamic>> users = [];
  Map<String, String> av = {};
  bool loading = true;
  String err = '';

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    deb?.cancel();
    ctl.dispose();
    super.dispose();
  }

  void _changed(String v) {
    deb?.cancel();
    deb = Timer(const Duration(milliseconds: 350), () => _search(v));
  }

  Future<void> _search(String q) async {
    setState(() { loading = true; err = ''; });
    final d = await Api.get('/api/feed.php?a=find&q=${Uri.encodeComponent(q.trim())}');
    if (!mounted) return;
    if (d['users'] is! List) {
      setState(() { loading = false; err = (d['error'] ?? 'Could not search.').toString(); });
      return;
    }
    setState(() {
      loading = false;
      users = (d['users'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      av = avMap(d['av']);
    });
  }

  Future<void> _follow(Map<String, dynamic> x) async {
    final d = await Api.post('/api/feed.php?a=follow', {'id': x['uid']});
    if (!mounted) return;
    if (d['error'] != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(d['error'].toString())));
      return;
    }
    setState(() => x['fol'] = d['following'] == true);
  }

  Widget _row(Map<String, dynamic> x) {
    final who = x['who'].toString();
    final flag = flagOf((x['cc'] ?? '').toString());
    final fol = x['fol'] == true;
    return ListTile(
      onTap: () async {
        await Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => UserScreen(uid: (x['uid'] as num).toInt())));
        if (mounted) _search(ctl.text);
      },
      leading: ZAvatar(
          uid: (x['uid'] as num).toInt(),
          pv: (x['pv'] as num?)?.toInt() ?? 0,
          svg: av[who] ?? '',
          size: 46),
      title: Text(x['name'].toString() + (flag.isEmpty ? '' : '  ' + flag), style: zf(16, w: FontWeight.w900)),
      subtitle: Text('${x['xp']} XP', style: zf(13, c: zMute)),
      trailing: SizedBox(
        height: 36,
        child: ElevatedButton(
          onPressed: () => _follow(x),
          style: ElevatedButton.styleFrom(
            backgroundColor: fol ? Colors.white : ZTheme.accent.value,
            foregroundColor: fol ? ZTheme.accent.value : Colors.white,
            elevation: 0,
            side: BorderSide(color: ZTheme.accent.value, width: 2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: Text(fol ? 'Following' : 'Follow', style: zf(13, w: FontWeight.w900, c: fol ? ZTheme.accent.value : Colors.white)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (err.isNotEmpty) {
      body = Center(child: Text(err, style: zf(16)));
    } else if (users.isEmpty) {
      body = Center(child: Text('No learners found.', style: zf(16, c: zMute)));
    } else {
      body = ListView(children: [
        if (ctl.text.trim().isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Text('Suggested learners', style: zf(18, w: FontWeight.w900)),
          ),
        for (final x in users) _row(x),
      ]);
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 8),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back_ios_new_rounded)),
              Expanded(
                child: TextField(
                  controller: ctl,
                  onChanged: _changed,
                  decoration: InputDecoration(
                    hintText: 'Search learners by name',
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ]),
          ),
          Expanded(child: body),
        ]),
      ),
    );
  }
}
