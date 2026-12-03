import 'settings.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'api.dart';
import 'avatar.dart';
import 'topbar.dart';
import 'social.dart';
import 'delete_account.dart';
import 'terms.dart';

class ProfileScreen extends StatefulWidget {
  final Me me;
  const ProfileScreen({super.key, required this.me});
  @override
  State<ProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends State<ProfileScreen> {
  late int pv = widget.me.pv;
  bool busy = false;
  int followers = 0, following = 0;
  String cc = '';

  @override
  void initState() {
    super.initState();
    _social();
  }

  Future<void> _social() async {
    final d = await Api.get('/api/feed.php?a=user&id=${widget.me.id}');
    if (!mounted || d['user'] is! Map) return;
    final x = Map<String, dynamic>.from(d['user'] as Map);
    setState(() {
      followers = (x['followers'] as num?)?.toInt() ?? 0;
      following = (x['following'] as num?)?.toInt() ?? 0;
      cc = (x['cc'] ?? '').toString();
    });
  }

  Future<void> _country() async {
    final c = await pickCountry(context);
    if (c == null) return;
    final d = await Api.post('/api/feed.php?a=country', {'cc': c});
    if (!mounted) return;
    if (d['error'] == null) setState(() => cc = c);
  }

  Widget _count(int n, String t) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$n', style: GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.w900)),
        Text(t, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFF777777))),
      ]);

  void _snack(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  void _finish(Map<String, dynamic> d) {
    if (!mounted) return;
    if (d['error'] != null) {
      setState(() => busy = false);
      _snack(d['error'].toString());
      return;
    }
    setState(() {
      busy = false;
      pv = (d['pv'] as num?)?.toInt() ?? 0;
    });
    ZingTopBar.bump();
  }

  Future<void> _gallery() async {
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.gallery, maxWidth: 800, maxHeight: 800, imageQuality: 85);
      if (x == null) return;
      setState(() => busy = true);
      final bytes = await x.readAsBytes();
      _finish(await Api.post('/api/avatar.php?a=upload', {'data': base64Encode(bytes)}));
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        _snack('Could not open your photos.');
      }
    }
  }

  Future<void> _google() async {
    setState(() => busy = true);
    final r = await googlePhoto(widget.me.email, interactive: true);
    if (!mounted) return;
    if (r.isNotEmpty) {
      setState(() => busy = false);
      _snack(r);
      return;
    }
    final d = await Api.get('/api/me.php');
    _finish(d['error'] != null ? {'pv': pv} : {'pv': d['pv']});
  }

  Future<void> _remove() async {
    setState(() => busy = true);
    _finish(await Api.post('/api/avatar.php?a=remove', {}));
  }

  void _sheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from gallery'),
              onTap: () { Navigator.pop(ctx); _gallery(); }),
          ListTile(
              leading: const Icon(Icons.account_circle_rounded),
              title: const Text('Use my Google photo'),
              onTap: () { Navigator.pop(ctx); _google(); }),
          if (pv > 0)
            ListTile(
                leading: const Icon(Icons.face_rounded),
                title: const Text('Use my cartoon'),
                onTap: () { Navigator.pop(ctx); _remove(); }),
        ]),
      ),
    );
  }

  Widget _tile(BuildContext context, Widget icon, String big, String small) {
    final w = (MediaQuery.of(context).size.width - 52) / 2;
    return Container(
      width: w,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
          borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        SizedBox(width: 36, child: Center(child: icon)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(big, style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w900)),
            Text(small,
                style: GoogleFonts.poppins(
                    fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF777777))),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(padding: EdgeInsets.zero, children: [
        Container(
          color: const Color(0xFFDDF4FF),
          height: 300,
          child: Stack(children: [
            Positioned.fill(
              child: pv > 0
                  ? Center(child: ZAvatar(uid: me.id, pv: pv, svg: me.avatar, size: 190))
                  : Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: SvgPicture.string(me.avatar, fit: BoxFit.contain, alignment: Alignment.bottomCenter),
                    ),
            ),
            SafeArea(
              child: IconButton(
                  onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close, size: 32)),
            ),
              SafeArea(child: Align(alignment: Alignment.topRight, child: IconButton(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())), icon: const Icon(Icons.settings_rounded, size: 30)))),
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Center(
                child: busy
                    ? const CircularProgressIndicator()
                    : ElevatedButton.icon(
                        onPressed: _sheet,
                        icon: const Icon(Icons.photo_camera_rounded),
                        label: const Text('Change photo'),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF1CB0F6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                      ),
              ),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(me.name, style: GoogleFonts.poppins(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text('JOINED ${me.joined}',
                style: GoogleFonts.poppins(
                    fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF999999))),
            const SizedBox(height: 16),
            Row(children: [
              _count(following, 'Following'),
              const SizedBox(width: 32),
              _count(followers, 'Followers'),
            ]),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _country,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
                    borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Text(cc.isEmpty ? '\u{1F30D}' : flagOf(cc), style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(cc.isEmpty ? 'Choose your country' : (countries[cc] ?? cc),
                        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ]),
              ),
            ),
            const SizedBox(height: 20),
            Text('Overview', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Wrap(spacing: 12, runSpacing: 12, children: [
              _tile(context, const Icon(Icons.local_fire_department, color: Color(0xFFFF9600), size: 30), '${me.streak} days', 'Day streak'),
              _tile(context, const Icon(Icons.bolt, color: Color(0xFFFFC800), size: 30), '${me.xp}', 'Total XP'),
              _tile(context, const ChargeIcon(size: 20), '${me.charges}', 'Charges'),
              _tile(context, const Icon(Icons.check_circle, color: Color(0xFF58CC02), size: 28), '${me.lessons}', 'Lessons done'),
              _tile(context, const Icon(Icons.star_rounded, color: Color(0xFFFFC800), size: 30), '${me.stars}', 'Stars'),
              _tile(context, const Icon(Icons.menu_book_rounded, color: Color(0xFF1CB0F6), size: 28), '${me.subjects}', 'Subjects'),
            ]),
            const SizedBox(height: 24),
            const Divider(),
            const Center(child: PrivacyPolicyButton()),
            const Center(child: DeleteAccountButton()),
            const SizedBox(height: 24),
          ]),
        ),
      ]),
    );
  }
}
