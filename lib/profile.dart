import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'topbar.dart';

class ProfileScreen extends StatelessWidget {
  final Me me;
  const ProfileScreen({super.key, required this.me});

  Widget _tile(BuildContext context, Widget icon, String big, String small) {
    final w = (MediaQuery.of(context).size.width - 52) / 2;
    return Container(
      width: w,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
          borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        SizedBox(width: 36, child: Center(child: icon)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(big, style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w900)),
            Text(small, style: GoogleFonts.nunito(fontSize: 13, fontWeight: FontWeight.w700, color: const Color(0xFF777777))),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(padding: EdgeInsets.zero, children: [
        Container(
          color: const Color(0xFFDDF4FF),
          height: 300,
          child: Stack(children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: SvgPicture.string(me.avatar, fit: BoxFit.contain, alignment: Alignment.bottomCenter),
              ),
            ),
            SafeArea(
              child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, size: 32)),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(me.name, style: GoogleFonts.nunito(fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text('JOINED ${me.joined}',
                style: GoogleFonts.nunito(fontSize: 14, fontWeight: FontWeight.w800, color: const Color(0xFF999999))),
            const SizedBox(height: 20),
            Text('Overview', style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Wrap(spacing: 12, runSpacing: 12, children: [
              _tile(context, const Icon(Icons.local_fire_department, color: Color(0xFFFF9600), size: 30), '${me.streak} days', 'Day streak'),
              _tile(context, const Icon(Icons.bolt, color: Color(0xFFFFC800), size: 30), '${me.xp}', 'Total XP'),
              _tile(context, const ChargeIcon(size: 20), '${me.charges}', 'Charges'),
              _tile(context, const Icon(Icons.check_circle, color: Color(0xFF58CC02), size: 28), '${me.lessons}', 'Lessons done'),
              _tile(context, const Icon(Icons.star_rounded, color: Color(0xFFFFC800), size: 30), '${me.stars}', 'Stars'),
              _tile(context, const Icon(Icons.menu_book_rounded, color: Color(0xFF1CB0F6), size: 28), '${me.subjects}', 'Subjects'),
            ]),
          ]),
        ),
      ]),
    );
  }
}
