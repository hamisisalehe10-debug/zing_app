import 'haswa_landing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'api.dart';
import 'auth.dart';
import 'gate.dart';
import 'illustrations.dart';
import 'svganim.dart';
import 'widgets.dart';

const _wave =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1080 90"><path d="M0 90V45C160 -5 330 -5 540 40S900 90 1080 30V90Z" fill="#08C49A"/></svg>';

class LandingScreen extends StatelessWidget {
  final List<Subject> subjects;
  final bool offline;
  const LandingScreen(
      {super.key, required this.subjects, this.offline = false});

  void _auth(BuildContext c, String mode) => Navigator.of(c)
      .push(MaterialPageRoute(builder: (_) => AuthScreen(mode: mode)));

  Widget _pad(Widget w) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: w);

  Widget _art(Widget w) => Padding(
      padding: const EdgeInsets.only(top: 18), child: Center(child: w));

  Widget _cartoon(String asset) => _art(ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: AnimSvg(asset: asset)));

  Widget _block(String title, String text, List<Widget> extra) => _pad(Padding(
        padding: const EdgeInsets.only(top: 46),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: zt(38, w: FontWeight.w900, c: kEm, h: 1.1)),
          const SizedBox(height: 14),
          Text(text,
              style: zt(18,
                  w: FontWeight.w600, c: const Color(0xFF666666), h: 1.5)),
          ...extra,
        ]),
      ));

  Widget _card(BuildContext context, Subject s) => Opacity(
        opacity: s.ready ? 1 : .55,
        child: Raised(
          color: Colors.white,
          edge: kLine,
          outline: kLine,
          onTap: s.ready ? () => _auth(context, 'signup') : null,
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
        ),
      );

  @override
  Widget build(BuildContext context) => HaSwaLanding(
      onSignup: () => _auth(context, 'signup'),
      onLogin: () => _auth(context, 'login'));

  // ignore: unused_element
  Widget _oldBuild(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: kLine, width: 2))),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SvgPicture.asset('assets/zingo-logo.svg', height: 46),
                  ZBtn('Get started',
                      small: true, onTap: () => _auth(context, 'signup')),
                ]),
          ),
          Expanded(
            child: ListView(padding: EdgeInsets.zero, children: [
              _pad(Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AnimSvg(asset: 'assets/friends.svg', maxWidth: 560),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 10, 4, 20),
                        child: Text('The most fun way to learn school subjects!',
                            style: zt(28, w: FontWeight.w900, h: 1.25)),
                      ),
                      ZBtn('Get started', onTap: () => _auth(context, 'signup')),
                      const SizedBox(height: 12),
                      ZBtn('I already have an account',
                          kind: 'ghost', onTap: () => _auth(context, 'login')),
                    ]),
              )),
              _block(
                  'free. fun. effective.',
                  'Learning with Zing is fun. Quick, bite-sized lessons let you earn XP and unlock new levels while you master the TIE curriculum.',
                  [_cartoon('assets/neema.svg')]),
              _pad(Padding(
                padding: const EdgeInsets.only(top: 46),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('pick a subject.',
                          style: zt(38, w: FontWeight.w900, c: kEm, h: 1.1)),
                      const SizedBox(height: 14),
                      if (offline) ...[
                        Text('Could not load subjects. ${Api.lastErr}',
                            style: zt(16,
                                w: FontWeight.w600, c: const Color(0xFF666666))),
                        const SizedBox(height: 12),
                        ZBtn('Try again',
                            kind: 'ghost',
                            small: true,
                            onTap: () => Navigator.of(context)
                                .pushAndRemoveUntil(
                                    MaterialPageRoute(
                                        builder: (_) => const Gate()),
                                    (_) => false)),
                      ] else
                        LayoutBuilder(builder: (c, box) {
                          final w = (box.maxWidth - 12) / 2;
                          return Wrap(spacing: 12, runSpacing: 12, children: [
                            for (final s in subjects)
                              SizedBox(width: w, child: _card(context, s)),
                          ]);
                        }),
                    ]),
              )),
              _block(
                  'stay motivated.',
                  'We make it easy to build a study habit with game-like features, fun challenges and reminders from your friendly mascot, Hos the owl.',
                  [_cartoon('assets/zuri.svg'), _art(const FlameDots())]),
              _block(
                  'personalized learning.',
                  'Lessons are bite-sized and adapt to you, so you learn at your own pace and keep getting better at every subject.',
                  [_cartoon('assets/juma.svg')]),
              _block(
                  'your learning path.',
                  'Go step by step, from easy to hard, unlocking a new lesson every time you finish one.',
                  [_art(const PathIll())]),
              _block(
                  'right answer, celebrate!',
                  'Every correct answer earns you points, and Hos celebrates with you.',
                  [_art(const QuizIll())]),
              Container(
                margin: const EdgeInsets.only(top: 52),
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 40),
                color: kEm,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Ready to start?',
                          style: zt(30, w: FontWeight.w900, c: Colors.white)),
                      const SizedBox(height: 16),
                      ZBtn('Get started',
                          kind: 'light', onTap: () => _auth(context, 'signup')),
                    ]),
              ),
              _Footer(
                subjects: subjects,
                onSignup: () => _auth(context, 'signup'),
                onLogin: () => _auth(context, 'login'),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final List<Subject> subjects;
  final VoidCallback onSignup, onLogin;
  const _Footer(
      {required this.subjects, required this.onSignup, required this.onLogin});

  Widget _h(String t) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 12),
      child: Text(t, style: zt(22, w: FontWeight.w900, c: Colors.white)));

  Widget _link(String t, VoidCallback? tap) => GestureDetector(
        onTap: tap,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(t,
              style: zt(16,
                  w: FontWeight.w700,
                  c: Colors.white.withAlpha(tap == null ? 153 : 217))),
        ),
      );

  Widget _pb(String asset) => Container(
        constraints: const BoxConstraints(minHeight: 66),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Image.asset(asset, height: 46, fit: BoxFit.contain),
      );

  @override
  Widget build(BuildContext context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SvgPicture.string(_wave,
                width: double.infinity, height: 60, fit: BoxFit.fill),
            Container(
              color: kEm,
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 30),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                _h('Subjects'),
                                for (final s in subjects)
                                  _link(s.name, s.ready ? onSignup : null),
                              ])),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                _h('Zing'),
                                _link('Get started', onSignup),
                                _link('Log in', onLogin),
                              ])),
                        ]),
                    const SizedBox(height: 16),
                    _h('Our partners'),
                    Wrap(spacing: 12, runSpacing: 12, children: [
                      _pb('assets/partners/haswa.png'),
                      _pb('assets/partners/tie.png'),
                    ]),
                    const SizedBox(height: 26),
                    Text(
                        '\u00a9 2026 Zing. Based on the Tanzania Institute of Education (TIE) curriculum.',
                        style: zt(13,
                            w: FontWeight.w600,
                            c: Colors.white.withAlpha(217))),
                  ]),
            ),
          ]);
}
