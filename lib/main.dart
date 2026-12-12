import 'seasonal.dart';
import 'stats.dart';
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
  ZTheme.ensureLoaded();
  ZTheme.accent.addListener(() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void rebuild(Element e) {
        e.markNeedsBuild();
        e.visitChildren(rebuild);
      }

      WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
    });
  });
  runApp(const ZingApp());
}

class ZingApp extends StatelessWidget {
  const ZingApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Color>(
      valueListenable: ZTheme.accent,
      builder: (_, ac, __) => MaterialApp(
        builder: (context, child) {
          final sc = MediaQuery.textScalerOf(context).scale(10) / 10;
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(sc * 0.85)),
            child: SeasonalOverlay(child: child ?? const SizedBox.shrink()),
          );
        },
        title: 'HaSwa',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: ac,
          textTheme: GoogleFonts.poppinsTextTheme(),
        ),
        home: const GovSplash(),
      ),
    );
}
