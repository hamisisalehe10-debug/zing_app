import 'dart:io' show Platform;
import 'package:url_launcher/url_launcher.dart';
import 'catalog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'api.dart';
import 'dashboard.dart';
import 'onboarding.dart';
import 'widgets.dart';
import 'lang.dart';

const Color _b1 = Color(0xFF0B79C7);
const Color _b3 = Color(0xFF5EB0EA);
const Color _ink = Color(0xFF1B2A41);
const Color _lineC = Color(0xFFB9C0C8);

const _gLogo =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48"><path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/><path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/><path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/><path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/></svg>';

TextStyle _p(double s, FontWeight w, Color c) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

class AuthScreen extends StatefulWidget {
  final String mode;
  const AuthScreen({super.key, this.mode = 'signup'});
  @override
  State<AuthScreen> createState() => _AuthState();
}

class _AuthState extends State<AuthScreen> {
  late String mode = widget.mode;
  final nm = TextEditingController();
  final em = TextEditingController();
  final pw = TextEditingController();
  String? err;
  bool busy = false;
  bool hide = true;

  @override
  void initState() {
    super.initState();
    nm.addListener(_r);
    em.addListener(_r);
    pw.addListener(_r);
  }

  void _r() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    nm.dispose();
    em.dispose();
    pw.dispose();
    super.dispose();
  }

  bool get _ready =>
      em.text.trim().isNotEmpty &&
      pw.text.isNotEmpty &&
      (mode != 'signup' || nm.text.trim().isNotEmpty);

  void _go(Map<String, dynamic> d) {
    final r = (d['redirect'] ?? '').toString();
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) => const CatalogHomeScreen()),
        (_) => false);
  }

  Future<void> _submit() async {
    setState(() {
      err = null;
      busy = true;
    });
    final d = await Api.post('/api/auth.php', {
      'action': mode == 'signup' ? 'register' : 'login',
      'name': nm.text,
      'email': em.text.trim(),
      'password': pw.text,
    });
    if (!mounted) return;
    if (d['ok'] == true) {
      _go(d);
    } else {
      setState(() {
        err = (d['error'] ?? 'Something went wrong.').toString();
        busy = false;
      });
    }
  }

  Future<void> _googleWin() async {
    setState(() {
      err = null;
      busy = true;
    });
    try {
      final s = await Api.post('/api/google_dev.php', {'a': 'start'});
      if (s['ok'] != true) throw (s['error'] ?? 'Could not start Google sign-in.');
      await launchUrl(Uri.parse(s['url'].toString()), mode: LaunchMode.externalApplication);
      for (var i = 0; i < 100; i++) {
        await Future.delayed(const Duration(seconds: 3));
        if (!mounted) return;
        final d = await Api.post('/api/google_dev.php', {'a': 'poll', 'sid': s['sid'], 'sec': s['sec']});
        if (d['ok'] == true) {
          _go(d);
          return;
        }
        if (d['wait'] != true) throw (d['error'] ?? 'Google sign-in failed.');
      }
      throw 'Timed out. Please try again.';
    } catch (e) {
      if (!mounted) return;
      setState(() {
        err = 'Google sign-in failed: $e';
        busy = false;
      });
    }
  }

  Future<void> _google() async {
    if (Platform.isWindows) return _googleWin();
    setState(() {
      err = null;
      busy = true;
    });
    try {
      final cfg = await Api.get('/api/app.php?a=config');
      final gid = (cfg['google'] ?? '').toString();
      if (gid.isEmpty) {
        throw 'Cannot reach the server for Google setup.';
      }
      final gs = GoogleSignIn(serverClientId: gid, scopes: ['email', 'profile']);
      await gs.signOut();
      final acc = await gs.signIn();
      if (acc == null) {
        if (mounted) setState(() => busy = false);
        return;
      }
      final auth = await acc.authentication;
      final token = auth.idToken;
      if (token == null) throw 'Google did not return a token.';
      final d = await Api.post('/api/google.php', {'credential': token});
      if (!mounted) return;
      if (d['ok'] == true) {
        _go(d);
      } else {
        setState(() {
          err = (d['error'] ?? 'Google sign-in failed.').toString();
          busy = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        err = 'Google sign-in failed: $e';
        busy = false;
      });
    }
  }

  Widget _back() => GestureDetector(
        onTap: () => Navigator.of(context).maybePop(),
        child: Container(
          width: 58,
          height: 58,
          decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                  colors: [_b1, _b3],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight)),
          child: const Icon(Icons.chevron_left_rounded,
              color: Colors.white, size: 38),
        ),
      );

  Widget _logo() => Container(
        width: 160,
        height: 160,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _b1, width: 5),
            boxShadow: const [
              BoxShadow(color: Color(0x330B79C7), blurRadius: 24)
            ]),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration:
              const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: SvgPicture.asset('assets/brand/haswa_icon.svg'),
        ),
      );

  Widget _field(TextEditingController c, String hint, IconData ic,
      {bool pass = false, TextInputType? kt}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: c,
        obscureText: pass && hide,
        keyboardType: kt,
        autocorrect: false,
        style: _p(16, FontWeight.w500, _ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: _p(15, FontWeight.w400, const Color(0xFF9AA4AF)),
          prefixIcon: Icon(ic, color: const Color(0xFF3A4350), size: 28),
          suffixIcon: pass
              ? IconButton(
                  icon: Icon(
                      hide
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: const Color(0xFF3A4350)),
                  onPressed: () => setState(() => hide = !hide))
              : null,
          contentPadding: const EdgeInsets.symmetric(vertical: 18),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _lineC, width: 1.6)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _b1, width: 2)),
        ),
      ),
    );
  }

  Widget _gbtn() => Opacity(
        opacity: busy ? .6 : 1,
        child: OutlinedButton(
          onPressed: busy ? null : _google,
          style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              side: const BorderSide(color: _lineC, width: 1.6),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14))),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            SvgPicture.string(_gLogo, height: 22),
            const SizedBox(width: 10),
            Text(tr('Continue with Google', 'Endelea na Google'),
                style: _p(15, FontWeight.w600, _ink)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = mode == 'signup';
    return Scaffold(
      backgroundColor: const Color(0xFFFBFCFE),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(alignment: Alignment.centerLeft, child: _back()),
                    const SizedBox(height: 14),
                    Text(
                        s
                            ? tr('Create account', 'Fungua akaunti')
                            : tr('Welcome', 'Karibu'),
                        textAlign: TextAlign.center,
                        style: _p(30, FontWeight.w800, Colors.black)),
                    const SizedBox(height: 22),
                    Center(child: _logo()),
                    const SizedBox(height: 28),
                    if (s)
                      _field(nm, tr('Your name', 'Jina lako'),
                          Icons.person_outline_rounded),
                    _field(em, tr('Email', 'Barua pepe'), Icons.mail_outline_rounded,
                        kt: TextInputType.emailAddress),
                    _field(pw, tr('Password (8+ characters)', 'Nenosiri (herufi 8+)'),
                        Icons.lock_outline_rounded,
                        pass: true),
                    const SizedBox(height: 4),
                    SizedBox(
                      height: 56,
                      child: ElevatedButton(
                        onPressed: (busy || !_ready) ? null : _submit,
                        style: ElevatedButton.styleFrom(
                            elevation: 0,
                            backgroundColor: _b1,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFF6AB7E8),
                            disabledForegroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14))),
                        child: busy
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                    strokeWidth: 3, color: Colors.white))
                            : Text(s ? tr('Sign Up', 'Jisajili') : tr('Sign In', 'Ingia'),
                                style: _p(18, FontWeight.w600, Colors.white)),
                      ),
                    ),
                    if (err != null) errBox(err!),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Row(children: [
                        const Expanded(child: Divider(color: _lineC)),
                        Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(tr('or', 'au'),
                                style: _p(14, FontWeight.w500,
                                    const Color(0xFF8A97A6)))),
                        const Expanded(child: Divider(color: _lineC)),
                      ]),
                    ),
                    _gbtn(),
                    Padding(
                      padding: const EdgeInsets.only(top: 22),
                      child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                                s
                                    ? tr('Already have an account? ', 'Tayari una akaunti? ')
                                    : tr("Don't have an account? ", 'Huna akaunti? '),
                                style: _p(15, FontWeight.w400, _ink)),
                            GestureDetector(
                              onTap: () => setState(() {
                                mode = s ? 'login' : 'signup';
                                err = null;
                              }),
                              child: Text(
                                  s
                                      ? tr('Sign in', 'Ingia')
                                      : tr('Sign up now!', 'Jisajili sasa!'),
                                  style: _p(15, FontWeight.w700, _b1)),
                            ),
                          ]),
                    ),
                    TextButton(
                        onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                                builder: (_) => const CatalogHomeScreen()),
                            (_) => false),
                        child: Text(tr('Continue as guest', 'Endelea bila akaunti'),
                            style: _p(14, FontWeight.w500, const Color(0xFF5B6572)))),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
