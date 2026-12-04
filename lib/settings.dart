import 'stats.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'lang.dart';
import 'voicepref.dart';
import 'feedback.dart';
import 'updater.dart';
import 'widgets.dart';

const Color _navy = Color(0xFF101F35);

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SState();
}

class _SState extends State<SettingsScreen> {
  String ver = '';
  String voice = 'm';

  @override
  void initState() {
    super.initState();
    VoicePref.get().then((v) {
      if (mounted) setState(() => voice = v);
    });
    PackageInfo.fromPlatform().then((i) {
      if (mounted) setState(() => ver = '${i.version} (${i.buildNumber})');
    });
  }

  Widget _lang(String code, String label) {
    final on = Lang.code.value == code;
    return GestureDetector(
      onTap: () => Lang.set(code),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: on ? const Color(0xFFE6F8F2) : Colors.white,
            border: Border.all(color: on ? ZTheme.accent.value : kLine, width: 2),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Expanded(child: Text(label, style: zt(16, w: FontWeight.w800, c: _navy))),
          if (on) Icon(Icons.check_circle_rounded, color: ZTheme.accent.value),
        ]),
      ),
    );
  }

  Widget _vopt(String code, String label) {
    final on = voice == code;
    return GestureDetector(
      onTap: () {
        setState(() => voice = code);
        VoicePref.set(code);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: on ? const Color(0xFFE6F8F2) : Colors.white,
            border: Border.all(color: on ? ZTheme.accent.value : kLine, width: 2),
            borderRadius: BorderRadius.circular(14)),
        child: Row(children: [
          Expanded(child: Text(label, style: zt(16, w: FontWeight.w800, c: _navy))),
          if (on) Icon(Icons.check_circle_rounded, color: ZTheme.accent.value),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
        valueListenable: Lang.code,
        builder: (context, _, __) => Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            iconTheme: const IconThemeData(color: _navy),
            title: Text(tr('Settings', 'Mipangilio'), style: zt(20, w: FontWeight.w900, c: _navy)),
          ),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            Text(tr('Language', 'Lugha'), style: zt(15, w: FontWeight.w900, c: _navy)),
            const SizedBox(height: 10),
            _lang('en', 'English'),
            _lang('sw', 'Kiswahili'),
            const SizedBox(height: 18),
            GestureDetector(
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const FeedbackScreen())),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: kLine, width: 2),
                    borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  const Icon(Icons.rate_review_rounded, color: Color(0xFFA560E8)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Text(tr('Feedback', 'Maoni'),
                          style: zt(16, w: FontWeight.w800, c: _navy))),
                  const Icon(Icons.chevron_right_rounded),
                ]),
              ),
            ),
            Text(tr('Lessons stay in their original language.', 'Masomo yanabaki katika lugha yake ya asili.'),
                style: zt(12, w: FontWeight.w600, c: const Color(0xFF6B7785))),
            const SizedBox(height: 26),
            Text(tr('HaSwa AI voice', 'Sauti ya HaSwa AI'), style: zt(15, w: FontWeight.w900, c: _navy)),
            const SizedBox(height: 10),
            _vopt('f', tr('Female', 'Kike')),
            _vopt('m', tr('Male', 'Kiume')),
            const SizedBox(height: 26),
            Text(tr('App version', 'Toleo la programu'), style: zt(15, w: FontWeight.w900, c: _navy)),
            const SizedBox(height: 6),
            Text(ver.isEmpty ? '...' : ver, style: zt(16, w: FontWeight.w700, c: _navy)),
            const SizedBox(height: 16),
            ZBtn(tr('Check for updates', 'Angalia masasisho'),
                onTap: () => Updater.check(context, manual: true)),
          ]),
        ),
      );
}
