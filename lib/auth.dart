import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'api.dart';
import 'dashboard.dart';
import 'onboarding.dart';
import 'widgets.dart';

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
      final r = (d['redirect'] ?? '').toString();
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
              builder: (_) => r.contains('onboarding')
                  ? const OnboardingScreen()
                  : const DashboardScreen()),
          (_) => false);
    } else {
      setState(() {
        err = (d['error'] ?? 'Something went wrong.').toString();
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
                            SvgPicture.asset('assets/zingo-logo.svg', height: 44)),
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
