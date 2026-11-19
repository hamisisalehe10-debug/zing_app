import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'api.dart';
import 'inbox.dart';
import 'chat.dart';

class Notif {
  static final ValueNotifier<int> unread = ValueNotifier<int>(0);
  static final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>();
  static bool _ready = false;
  static bool _opened = false;

  /// Call once at startup (main.dart). Safe if Firebase is not configured.
  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _ready = true;
      FirebaseMessaging.onMessage.listen((_) => refresh());
      FirebaseMessaging.instance.onTokenRefresh.listen(_send);
      FirebaseMessaging.onMessageOpenedApp.listen((_) => _openInbox());
    } catch (_) {
      _ready = false;
    }
  }

  /// Call when the user is logged in (dashboard): asks permission, registers the phone, loads the badge.
  static Future<void> start() async {
    refresh();
    if (!_ready) return;
    try {
      final s = await FirebaseMessaging.instance.requestPermission();
      if (s.authorizationStatus == AuthorizationStatus.denied) return;
      final t = await FirebaseMessaging.instance.getToken();
      if (t != null) await _send(t);
      if (!_opened) {
        _opened = true;
        final m = await FirebaseMessaging.instance.getInitialMessage();
        if (m != null) _openInbox();
      }
    } catch (_) {}
  }

  static void _openInbox() {
    final s = navKey.currentState;
    if (s == null) return;
    s.push(MaterialPageRoute(builder: (_) => const InboxScreen()));
  }

  static Future<void> _send(String t) async {
    await Api.post('/api/notif.php', {'a': 'token', 'token': t, 'platform': 'android'});
  }

  static void apply(Map<String, dynamic> d) {
    final u = d['unread'];
    if (u is num) unread.value = u.toInt();
  }

  static Future<void> refresh() async {
    final d = await Api.get('/api/notif.php?a=list');
    apply(d);
    Chat.refreshUnread();
  }
}
