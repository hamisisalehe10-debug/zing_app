import 'lang.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'notif.dart';
import 'govsplash.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadConfig();
  await Api.init();
  await Lang.load();
  await Notif.init();
  runApp(const ZingApp());
}

class ZingApp extends StatelessWidget {
  const ZingApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        builder: (context, child) {
          final sc = MediaQuery.textScalerOf(context).scale(10) / 10;
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(sc * 0.85)),
            child: child ?? const SizedBox.shrink(),
          );
        },
        title: 'HaSwa',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF08C49A),
          textTheme: GoogleFonts.poppinsTextTheme(),
        ),
        home: const GovSplash(),
      );
}
