import 'stats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'api.dart';

class ZAvatar extends StatelessWidget {
  final int uid, pv;
  final String svg;
  final double size;
  const ZAvatar({super.key, required this.uid, required this.pv, required this.svg, this.size = 44});

  Widget _cartoon() => svg.isEmpty
      ? Icon(Icons.person, color: ZTheme.accent.value)
      : SvgPicture.string(svg, fit: BoxFit.cover, alignment: Alignment.topCenter);

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFDDF4FF)),
        child: ClipOval(
          child: pv > 0
              ? Image.network('$baseUrl/api/avatar.php?a=get&u=$uid&v=$pv',
                  headers: Api.imgHeaders,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => _cartoon())
              : _cartoon(),
        ),
      );
}

/// Returns '' on success, otherwise a message for the user.
Future<String> googlePhoto(String email, {bool interactive = false}) async {
  try {
    final gs = GoogleSignIn();
    var acc = await gs.signInSilently();
    if (acc == null && interactive) acc = await gs.signIn();
    if (acc == null) return 'No Google account found.';
    if (acc.email.toLowerCase() != email.toLowerCase()) {
      return 'That Google account is not the one you signed up with.';
    }
    final url = acc.photoUrl;
    if (url == null || url.isEmpty) return 'Your Google account has no photo.';
    final d = await Api.post('/api/avatar.php?a=google', {'url': url});
    return d['error'] == null ? '' : d['error'].toString();
  } catch (_) {
    return 'Could not reach Google.';
  }
}
