import 'geo_picker.dart';
import 'stats.dart';
import 'bottombar.dart';
import 'gate.dart';
import 'lang.dart';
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

  static const Color _ink = Color(0xFF1B2A41), _mute = Color(0xFF6B7785);

  Future<void> _confirmLogout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(tr('Log out?', 'Kutoka?')),
        content: Text(tr('You can log in again anytime.',
            'Unaweza kuingia tena wakati wowote.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(tr('Cancel', 'Ghairi'))),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('Log out', 'Toka'))),
        ],
      ),
    );
    if (ok == true) _logout();
  }

  Future<void> _logout() async {
    await Api.post('/api/auth.php', {'action': 'logout'});
    if (!mounted) return;
    _toGate();
  }

  void _toGate() => Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const Gate()), (_) => false);

  Widget _row(Color ac, IconData ic, String t, String sub, VoidCallback go) =>
      InkWell(
        onTap: go,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(children: [
            Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                    color: Color.alphaBlend(ac.withAlpha(30), Colors.white),
                    borderRadius: BorderRadius.circular(16)),
                child: Icon(ic, color: ac, size: 28)),
            const SizedBox(width: 16),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(t,
                      style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: _ink)),
                  const SizedBox(height: 2),
                  Text(sub,
                      style: GoogleFonts.poppins(fontSize: 13.5, color: _mute)),
                ])),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF8A97A6)),
          ]),
        ),
      );

  Widget _group(List<Widget> rows) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFE8EEF5)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 5))
            ]),
        child: Column(children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 88, endIndent: 18),
            rows[i],
          ],
        ]),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(26, 26, 26, 10),
        child: Text(t,
            style: GoogleFonts.poppins(
                fontSize: 15, fontWeight: FontWeight.w600, color: _mute)),
      );

  Widget _avatar(Color ac) {
    final me = widget.me;
    return GestureDetector(
      onTap: busy ? null : _sheet,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.alphaBlend(ac.withAlpha(40), Colors.white)),
            child: ClipOval(
                child: pv > 0
                    ? ZAvatar(uid: me.id, pv: pv, svg: me.avatar, size: 150)
                    : SvgPicture.string(me.avatar,
                        fit: BoxFit.cover, alignment: Alignment.bottomCenter))),
        Positioned(
            right: 0,
            bottom: 0,
            child: Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x22000000), blurRadius: 8)
                    ]),
                child: busy
                    ? Padding(
                        padding: const EdgeInsets.all(11),
                        child: CircularProgressIndicator(
                            strokeWidth: 3, color: ac))
                    : Icon(Icons.photo_camera_rounded, color: ac, size: 24))),
      ]),
    );
  }

  Widget _page(BuildContext context, Color ac) {
    final me = widget.me;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: ListView(padding: EdgeInsets.zero, children: [
        SafeArea(
            bottom: false,
            child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                        onTap: () => Navigator.of(context).pop(),
                        borderRadius: BorderRadius.circular(40),
                        child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                    colors: [ac, ac.withAlpha(190)])),
                            child: const Icon(Icons.arrow_back_ios_new_rounded,
                                color: Colors.white, size: 22)))))),
        const SizedBox(height: 6),
        Center(child: _avatar(ac)),
        const SizedBox(height: 16),
        Center(
            child: Text(me.name,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    fontSize: 26, fontWeight: FontWeight.w700, color: _ink))),
        Center(
            child: Text(tr('Student', 'Mwanafunzi'),
                style: GoogleFonts.poppins(fontSize: 17, color: _mute))),
        const SizedBox(height: 18),
        Center(
            child: ElevatedButton(
                onPressed: _confirmLogout,
                style: ElevatedButton.styleFrom(
                    backgroundColor: ac,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(230, 54),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18))),
                child: Text(tr('Logout', 'Toka'),
                    style: GoogleFonts.poppins(
                        fontSize: 18, fontWeight: FontWeight.w600)))),
        _label(tr('Account', 'Akaunti')),
        _group([
          _row(
              ac,
              Icons.badge_rounded,
              tr('Personal information', 'Taarifa binafsi'),
              tr('Name, email and account details',
                  'Jina, email na taarifa za akaunti'),
              () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => _PersonalInfo(me: me, ac: ac)))),
          _row(
              ac,
              Icons.bar_chart_rounded,
              tr('Learning statistics', 'Takwimu za kujifunza'),
              tr('Your progress by subject', 'Maendeleo yako kwa kila somo'),
              () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ZingStatsScreen()))),
        ]),
        _label(tr('Preferences', 'Mapendeleo')),
        _group([
          _row(
              ac,
              Icons.palette_rounded,
              tr('Theme', 'Mandhari'),
              tr('Colour and look', 'Rangi na muonekano'),
              () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const ZingThemeScreen()))),
          _row(
              ac,
              Icons.settings_rounded,
              tr('Settings', 'Mipangilio'),
              tr('App settings', 'Mipangilio ya app'),
              () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const SettingsScreen()))),

        ]),
        _label(tr('More', 'Zaidi')),
        const Center(child: PrivacyPolicyButton()),
        const Center(child: DeleteAccountButton()),
        const SizedBox(height: 28),
      ]),
      bottomNavigationBar: const ZingBottomBar(current: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    ZTheme.ensureLoaded();
    return ValueListenableBuilder<Color>(
      valueListenable: ZTheme.accent,
      builder: (_, ac, __) => _page(context, ac),
    );
  }
}

class _PersonalInfo extends StatefulWidget {
  final Me me;
  final Color ac;
  const _PersonalInfo({required this.me, required this.ac});
  @override
  State<_PersonalInfo> createState() => _PersonalInfoState();
}

class _PersonalInfoState extends State<_PersonalInfo> {
  bool _loaded = false, _saving = false;
  String _r0 = '', _d0 = '', _s0 = '';
  String _reg = '', _dis = '', _sch = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final d = await Api.get('/api/schoolinfo.php?a=get');
    if (!mounted) return;
    setState(() {
      if (d['ok'] == true) {
        _r0 = (d['region'] ?? '').toString();
        _d0 = (d['district'] ?? '').toString();
        _s0 = (d['school'] ?? '').toString();
        _reg = _r0;
        _dis = _d0;
        _sch = _s0;
      }
      _loaded = true;
    });
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _save() async {
    if (_reg.isEmpty || _dis.isEmpty || _sch.trim().isEmpty) {
      _msg(tr('Choose region, district and school',
          'Chagua mkoa, wilaya na shule'));
      return;
    }
    setState(() => _saving = true);
    final d = await Api.post('/api/schoolinfo.php?a=save',
        {'region': _reg, 'district': _dis, 'school': _sch.trim()});
    if (!mounted) return;
    setState(() => _saving = false);
    _msg(d['ok'] == true
        ? tr('Saved', 'Imehifadhiwa')
        : (d['error'] ?? 'Error').toString());
  }

  Widget _kv(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
              width: 110,
              child: Text(k,
                  style: GoogleFonts.poppins(
                      fontSize: 14, color: const Color(0xFF6B7785)))),
          Expanded(
              child: Text(v.isEmpty ? '\u2014' : v,
                  style: GoogleFonts.poppins(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1B2A41)))),
        ]),
      );

  BoxDecoration get _card => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: const Color(0xFFE8EEF5)));

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF7F9FC),
        appBar: AppBar(
            backgroundColor: widget.ac,
            foregroundColor: Colors.white,
            centerTitle: true,
            title: Text(tr('Personal information', 'Taarifa binafsi'),
                style: GoogleFonts.poppins(
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    color: Colors.white))),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Container(
              decoration: _card,
              child: Column(children: [
                _kv(tr('Name', 'Jina'), widget.me.name),
                const Divider(height: 1),
                _kv('Email', widget.me.email),
                const Divider(height: 1),
                _kv(tr('Joined', 'Alijiunga'), widget.me.joined),
                const Divider(height: 1),
                _kv(tr('Level', 'Kiwango'), 'Lower Secondary'),
              ])),
          const SizedBox(height: 14),
          Container(
              decoration: _card,
              padding: const EdgeInsets.all(18),
              child: !_loaded
                  ? const Center(
                      child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator()))
                  : GeoPicker(
                      region: _r0,
                      district: _d0,
                      school: _s0,
                      onChanged: (r, d, s) {
                        _reg = r;
                        _dis = d;
                        _sch = s;
                      })),
          const SizedBox(height: 14),
          SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                  onPressed: _saving ? null : _save,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: widget.ac,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18))),
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(tr('Save', 'Hifadhi'),
                          style: GoogleFonts.poppins(
                              fontSize: 17, fontWeight: FontWeight.w600)))),
          const SizedBox(height: 24),
        ]),
        bottomNavigationBar: const ZingBottomBar(current: 2),
      );
}
