import 'package:shared_preferences/shared_preferences.dart';

class VoicePref {
  static Future<String> get() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('voice') ?? 'm';
  }

  static Future<void> set(String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('voice', v);
  }
}
