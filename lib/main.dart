import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

void main() => runApp(const ZingApp());

class ZingApp extends StatelessWidget {
  const ZingApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Zing',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF2E6FD8),
        ),
        home: const HomeScreen(),
      );
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const SizedBox(height: 8),
              SvgPicture.asset('assets/zingo-logo.svg', height: 40),
              const Spacer(),
              SvgPicture.asset('assets/friends.svg'),
              const SizedBox(height: 24),
              const Text('Learn together',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              const Text('Lessons, XP and streaks with your friends.',
                  textAlign: TextAlign.center),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: () {},
                  child: const Text('Start',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
        ),
      );
}
