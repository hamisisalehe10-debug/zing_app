import 'stats.dart';
import 'lang.dart';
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
  return; // welcome removed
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
          Padding(
              padding: EdgeInsets.only(top: 2, right: 8),
              child: Icon(Icons.check_circle, size: 18, color: ZTheme.accent.value)),
          Expanded(
              child: Text(t,
                  style: GoogleFonts.poppins(
                      fontSize: 15, fontWeight: FontWeight.w700, height: 1.3))),
        ]),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(tr('Welcome to Zing!', 'Karibu Zing!'),
            style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 24)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  tr('Before you start, please read and accept the Zing Guidelines and our Privacy Policy.', 'Kabla ya kuanza, tafadhali soma na ukubali Miongozo ya Zing na Sera yetu ya Faragha.'),
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 14),
              Text(tr('Zing Guidelines', 'Miongozo ya Zing'),
                  style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              _rule(tr('Be kind and respectful to everyone.', 'Kuwa mkarimu na mwenye heshima kwa kila mtu.')),
              _rule(tr('No bullying, hate or inappropriate posts and photos.', 'Hakuna uonevu, chuki wala machapisho na picha zisizofaa.')),
              _rule(tr('Keep your personal details private. Never share your password.', 'Weka taarifa zako binafsi siri. Usishiriki nenosiri lako kamwe.')),
              _rule(tr('Play fair. Do not cheat or misuse the app.', 'Cheza kwa haki. Usidanganye wala kutumia vibaya programu.')),
              _rule(tr('Tell us if something makes you feel unsafe.', 'Tuambie kama kuna kitu kinakufanya ujisikie huna usalama.')),
              _rule(tr('If you are under 18, use Zing with a parent or guardian\'s permission.', 'Kama una chini ya miaka 18, tumia Zing kwa ruhusa ya mzazi au mlezi.')),
              _rule(tr('In our app we have gathered pictures that suit student learning. They are not for spam or for the theft of materials.', 'Katika programu yetu tumekusanya picha zinazofaa kwa kujifunza kwa wanafunzi. Hazikusudiwa kwa spam wala wizi wa vifaa.')),
              TextButton.icon(
                onPressed: openPrivacy,
                icon: Icon(Icons.open_in_new, size: 18, color: ZTheme.accent.value),
                label: Text(tr('Read the Privacy Policy', 'Soma Sera ya Faragha'),
                    style: GoogleFonts.poppins(
                        color: ZTheme.accent.value, fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: ZTheme.accent.value,
                value: agree,
                onChanged: (v) => setState(() => agree = v == true),
                title: Text(tr('I agree to the Zing Guidelines and Privacy Policy', 'Nakubali Miongozo ya Zing na Sera ya Faragha'),
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w800)),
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
                  backgroundColor: ZTheme.accent.value,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: Text(tr('Continue', 'Endelea'),
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w900, fontSize: 17)),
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
          icon: Icon(Icons.privacy_tip_outlined, color: ZTheme.accent.value),
          label: Text('Privacy Policy',
              style: GoogleFonts.poppins(
                  color: ZTheme.accent.value, fontWeight: FontWeight.w800, fontSize: 16)),
        ),
      );
}
