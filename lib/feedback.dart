import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api.dart';
import 'bottombar.dart';
import 'admin.dart';

const Color _teal = Color(0xFF08C49A);
const Color _ink = Color(0xFF101F35);
const Color _grey = Color(0xFF8A97A6);
const Color _gold = Color(0xFFFFC800);

TextStyle _f(double s, {FontWeight w = FontWeight.w700, Color c = _ink}) =>
    GoogleFonts.nunito(fontSize: s, fontWeight: w, color: c);

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});
  @override
  State<FeedbackScreen> createState() => _FeedbackState();
}

class _FeedbackState extends State<FeedbackScreen> {
  int stars = 0;
  String type = 'idea';
  final box = TextEditingController();
  bool sending = false;
  bool done = false;
  bool isAdmin = false;

  @override
  void initState() {
    super.initState();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    try {
      final d = await Api.get('/api/admin.php?a=me');
      if (mounted && d['admin'] == true) setState(() => isAdmin = true);
    } catch (_) {}
  }

  @override
  void dispose() {
    box.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = box.text.trim();
    if (text.length < 3) {
      _snack('Please write a few words first.');
      return;
    }
    setState(() => sending = true);
    final d = await Api.post('/api/feedback.php',
        {'a': 'send', 'rating': stars, 'type': type, 'msg': text});
    if (!mounted) return;
    setState(() => sending = false);
    if (d['ok'] == true) {
      box.clear();
      setState(() {
        done = true;
        stars = 0;
      });
    } else {
      _snack((d['error'] ?? 'Not sent. Check your connection and try again.').toString());
    }
  }

  void _snack(String t) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(t, style: _f(14, c: Colors.white))));
  }

  Widget _typeChip(String key, String label, IconData ic) {
    final on = type == key;
    return GestureDetector(
      onTap: () => setState(() => type = key),
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
            color: on ? _teal : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: on ? _teal : const Color(0xFFE5E5E5), width: 2)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ic, size: 18, color: on ? Colors.white : _grey),
          const SizedBox(width: 6),
          Text(label, style: _f(14, w: FontWeight.w900, c: on ? Colors.white : _ink)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kb = MediaQuery.of(context).viewInsets.bottom > 0;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [
          Expanded(child: Text('Feedback', style: _f(28, w: FontWeight.w900))),
          if (isAdmin)
            IconButton(
                tooltip: 'Admin',
                icon: const Icon(Icons.admin_panel_settings_rounded,
                    color: _teal, size: 30),
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AdminScreen()))),
        ]),
          const SizedBox(height: 4),
          Text('Tell us what to improve. We read every message.',
              style: _f(15, w: FontWeight.w600, c: _grey)),
          const SizedBox(height: 18),
          if (done)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                  color: const Color(0xFFE8F9F5), borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const Icon(Icons.check_circle_rounded, color: _teal),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('Thank you! Your feedback was sent.',
                        style: _f(15, w: FontWeight.w800, c: _teal))),
              ]),
            ),
          Row(children: [
            for (var i = 1; i <= 5; i++)
              GestureDetector(
                onTap: () => setState(() => stars = i),
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Icon(i <= stars ? Icons.star_rounded : Icons.star_border_rounded,
                      size: 40, color: i <= stars ? _gold : const Color(0xFFD0D5DA)),
                ),
              ),
          ]),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              _typeChip('idea', 'Idea', Icons.lightbulb_rounded),
              _typeChip('problem', 'Problem', Icons.bug_report_rounded),
              _typeChip('praise', 'Praise', Icons.favorite_rounded),
            ]),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: box,
            minLines: 5,
            maxLines: 8,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            style: _f(16, w: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Write your message here',
              filled: true,
              fillColor: const Color(0xFFF0F2F5),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: sending ? null : _send,
            style: ElevatedButton.styleFrom(
                backgroundColor: _teal,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: sending
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white))
                : Text('Send', style: _f(17, w: FontWeight.w900, c: Colors.white)),
          ),
        ]),
      ),
      bottomNavigationBar: kb ? null : const ZingBottomBar(current: 4),
    );
  }
}
