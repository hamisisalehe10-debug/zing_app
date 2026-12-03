import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const zTeal = Color(0xFF08C49A);
const zLine = Color(0xFFE5E5E5);
const zMute = Color(0xFF777777);

TextStyle zf(double s, {FontWeight w = FontWeight.w700, Color c = const Color(0xFF3C3C3C)}) =>
    GoogleFonts.poppins(fontSize: s, fontWeight: w, color: c);

String ago(int ts) {
  final d = DateTime.now().millisecondsSinceEpoch ~/ 1000 - ts;
  if (d < 60) return 'now';
  if (d < 3600) return '${d ~/ 60}m';
  if (d < 86400) return '${d ~/ 3600}h';
  return '${d ~/ 86400}d';
}

String flagOf(String cc) => cc.length == 2
    ? String.fromCharCodes(cc.toUpperCase().codeUnits.map((c) => 0x1F1E6 + c - 65))
    : '';

Widget starsRow(int n, double size) => Row(mainAxisSize: MainAxisSize.min, children: [
      for (var k = 1; k <= 3; k++)
        Icon(Icons.star_rounded, size: size, color: k <= n ? const Color(0xFFFFC800) : zLine),
    ]);

Map<String, String> avMap(dynamic v) =>
    (v is Map ? v : {}).map((k, x) => MapEntry(k.toString(), x.toString()));

const countries = <String, String>{
  'TZ': 'Tanzania', 'KE': 'Kenya', 'UG': 'Uganda', 'RW': 'Rwanda', 'BI': 'Burundi',
  'CD': 'DR Congo', 'ZM': 'Zambia', 'MW': 'Malawi', 'MZ': 'Mozambique', 'ZW': 'Zimbabwe',
  'HaSwa AI': 'South Africa', 'NG': 'Nigeria', 'GH': 'Ghana', 'ET': 'Ethiopia', 'SO': 'Somalia',
  'SD': 'Sudan', 'EG': 'Egypt', 'MA': 'Morocco', 'DZ': 'Algeria', 'SN': 'Senegal',
  'CM': 'Cameroon', 'US': 'United States', 'CA': 'Canada', 'GB': 'United Kingdom',
  'FR': 'France', 'DE': 'Germany', 'IT': 'Italy', 'ES': 'Spain', 'NL': 'Netherlands',
  'SE': 'Sweden', 'NO': 'Norway', 'IN': 'India', 'PK': 'Pakistan', 'BD': 'Bangladesh',
  'CN': 'China', 'JP': 'Japan', 'KR': 'South Korea', 'SA': 'Saudi Arabia',
  'AE': 'United Arab Emirates', 'QA': 'Qatar', 'TR': 'Turkey', 'BR': 'Brazil',
  'MX': 'Mexico', 'AU': 'Australia',
};

Future<String?> pickCountry(BuildContext context) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * .7,
        child: ListView(children: [
          for (final e in countries.entries)
            ListTile(
              leading: Text(flagOf(e.key), style: const TextStyle(fontSize: 26)),
              title: Text(e.value),
              onTap: () => Navigator.pop(ctx, e.key),
            ),
        ]),
      ),
    );
