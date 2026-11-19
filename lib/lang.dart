import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Lang {
  static void _rebuild() {
    void v(Element e) {
      e.markNeedsBuild();
      e.visitChildren(v);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(v);
  }

  static final ValueNotifier<String> code = ValueNotifier('en');
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    code.value = p.getString('lang') ?? 'en';
  }

  static Future<void> set(String c) async {
    code.value = c;
    _rebuild();
    final p = await SharedPreferences.getInstance();
    await p.setString('lang', c);
  }
}

String tr(String en, String sw) => Lang.code.value == 'sw' ? sw : en;
