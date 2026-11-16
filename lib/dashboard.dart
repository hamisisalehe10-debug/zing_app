import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'api.dart';
import 'gate.dart';
import 'widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                      child: SvgPicture.asset('assets/zingo-logo.svg',
                          height: 40)),
                  const Spacer(),
                  SvgPicture.asset('assets/friends.svg'),
                  const SizedBox(height: 24),
                  Text('You are in!',
                      textAlign: TextAlign.center,
                      style: zt(26, w: FontWeight.w900)),
                  const SizedBox(height: 8),
                  Text('Your dashboard is coming in the next update.',
                      textAlign: TextAlign.center,
                      style: zt(16,
                          w: FontWeight.w600, c: const Color(0xFF666666))),
                  const Spacer(),
                  ZBtn('Log out', kind: 'ghost', onTap: () async {
                    await Api.post('/api/auth.php', {'action': 'logout'});
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const Gate()),
                        (_) => false);
                  }),
                ]),
          ),
        ),
      );
}
