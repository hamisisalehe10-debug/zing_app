import 'catalog.dart';
import 'package:flutter/material.dart';
import 'api.dart';
import 'dashboard.dart';
import 'landing.dart';
import 'terms.dart';

class Gate extends StatefulWidget {
  const Gate({super.key});
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  late final Future<Map<String, dynamic>> _f =
      Api.get('/api/app.php?a=subjects');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ensureTerms(context);
    });
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _f,
        builder: (context, s) {
          if (!s.hasData) return const Scaffold(backgroundColor: Colors.white);
          final d = s.data!;
          if (d['logged_in'] == true) return const CatalogHomeScreen();
          return LandingScreen(
              subjects: parseSubjects(d), offline: d['subjects'] == null);
        },
      );
}
