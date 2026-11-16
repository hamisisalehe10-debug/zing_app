import 'package:flutter/material.dart';
import 'splash.dart';

void main() => runApp(const ZingApp());

class ZingApp extends StatelessWidget {
  const ZingApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Zingo',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF2E6FD8),
        ),
        home: const SplashScreen(),
      );
}
