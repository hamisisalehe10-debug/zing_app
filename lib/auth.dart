import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'api.dart';
import 'dashboard.dart';
import 'onboarding.dart';
import 'widgets.dart';

const _gLogo =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48"><path fill="#EA4335" d="M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z"/><path fill="#4285F4" d="M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z"/><path fill="#FBBC05" d="M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z"/><path fill="#34A853" d="M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z"/></svg>';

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

  void _go(Map<String, dynamic> d) {
    final r = (d['redirect'] ?? '').toString();
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
            builder: (_) => r.contains('onboarding')
                ? const OnboardingScreen()
                : const DashboardScreen()),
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
      'email': em.text,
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

  Future<void> _google() async {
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

  Widget _tab(String label, String m) {
    final on = mode == m;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() {
          mode = m;
          err = null;
        }),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: on ? const Color(0xFFEAF7F3) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: on ? kEm : kLine, width: 2)),
          child: Center(
              child: Text(label,
                  style: zt(15,
                      w: FontWeight.w700,
                      c: on ? kEmd : const Color(0xFF777777)))),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint,
      {bool pass = false, TextInputType? kt}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        obscureText: pass,
        keyboardType: kt,
        style: zt(17, w: FontWeight.w600),
        decoration: InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: const Color(0xFFF7F7F7),
          contentPadding: const EdgeInsets.all(15),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kLine, width: 2)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kEm, width: 2)),
        ),
      ),
    );
  }

  Widget _gbtn() => Opacity(
        opacity: busy ? .6 : 1,
        child: Raised(
          color: Colors.white,
          edge: kLine,
          outline: kLine,
          onTap: busy ? null : _google,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SvgPicture.string(_gLogo, height: 22),
              const SizedBox(width: 10),
              Text('Continue with Google', style: zt(16, w: FontWeight.w800)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = mode == 'signup';
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                        child:
                            SvgPicture.asset('assets/zingo-logo.svg', height: 64)),
                    const SizedBox(height: 18),
                    Row(children: [
                      _tab('Create account', 'signup'),
                      const SizedBox(width: 8),
                      _tab('Log in', 'login'),
                    ]),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 20, 0, 16),
                      child: Text(s ? 'Create your profile' : 'Welcome back',
                          textAlign: TextAlign.center,
                          style: zt(26, w: FontWeight.w900)),
                    ),
                    _gbtn(),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text('or use your email',
                          textAlign: TextAlign.center,
                          style: zt(14,
                              w: FontWeight.w600, c: const Color(0xFF999999))),
                    ),
                    if (s) _field(nm, 'Your name'),
                    _field(em, 'Email', kt: TextInputType.emailAddress),
                    _field(pw, 'Password (8+ characters)', pass: true),
                    ZBtn(s ? 'Create account' : 'Log in',
                        onTap: busy ? null : _submit),
                    if (err != null) errBox(err!),
                    const SizedBox(height: 12),
                    ZBtn('Continue as guest',
                        kind: 'ghost', onTap: () => Navigator.of(context).pop()),
                  ]),
            ),
          ),
        ),
      ),
    );
  }
}
