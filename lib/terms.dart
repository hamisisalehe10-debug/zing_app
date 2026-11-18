import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

const privacyUrl = 'https://zingapp.alwaysdata.net/privacy.php';
const _green = Color(0xFF08C49A);

Future<void> openPrivacy() async {
  try {
    await launchUrl(Uri.parse(privacyUrl), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

Future<void> ensureTerms(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool('terms_ok_v1') == true) return;
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: _TermsDialog(onAccept: () async {
        await prefs.setBool('terms_ok_v1', true);
        if (ctx.mounted) Navigator.pop(ctx);
      }),
    ),
  );
}

class _TermsDialog extends StatefulWidget {
  final VoidCallback onAccept;
  const _TermsDialog({required this.onAccept});
  @override
  State<_TermsDialog> createState() => _TermsDialogState();
}

class _TermsDialogState extends State<_TermsDialog> {
  bool agree = false;

  Widget _rule(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(
              padding: EdgeInsets.only(top: 2, right: 8),
              child: Icon(Icons.check_circle, size: 18, color: _green)),
          Expanded(
              child: Text(t,
                  style: GoogleFonts.nunito(
                      fontSize: 15, fontWeight: FontWeight.w700, height: 1.3))),
        ]),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Welcome to Zing!',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 24)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  'Before you start, please read and accept the Zing Guidelines and our Privacy Policy.',
                  style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              Text('Zing Guidelines',
                  style: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              _rule('Be kind and respectful to everyone.'),
              _rule('No bullying, hate or inappropriate posts and photos.'),
              _rule('Keep your personal details private. Never share your password.'),
              _rule('Play fair. Do not cheat or misuse the app.'),
              _rule('Tell us if something makes you feel unsafe.'),
              _rule('If you are under 18, use Zing with a parent or guardian\'s permission.'),
              TextButton.icon(
                onPressed: openPrivacy,
                icon: const Icon(Icons.open_in_new, size: 18, color: _green),
                label: Text('Read the Privacy Policy',
                    style: GoogleFonts.nunito(
                        color: _green, fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: _green,
                value: agree,
                onChanged: (v) => setState(() => agree = v == true),
                title: Text('I agree to the Zing Guidelines and Privacy Policy',
                    style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: agree ? widget.onAccept : null,
              style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: Text('Continue',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w900, fontSize: 17)),
            ),
          ),
        ],
      );
}

class PrivacyPolicyButton extends StatelessWidget {
  const PrivacyPolicyButton({super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextButton.icon(
          onPressed: openPrivacy,
          icon: const Icon(Icons.privacy_tip_outlined, color: _green),
          label: Text('Privacy Policy',
              style: GoogleFonts.nunito(
                  color: _green, fontWeight: FontWeight.w800, fontSize: 16)),
        ),
      );
}
