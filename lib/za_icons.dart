import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

const Map<String, String> _kIco = {
  'plus': '<path d="M12 5v14M5 12h14"/>',
  'camera':
      '<path d="M4 8.5h3l1.5-2.5h7l1.5 2.5h3v10.5H4z"/><circle cx="12" cy="13.5" r="3.5"/>',
  'wave': '<path d="M4 10v4M8 6v12M12 3v18M16 7v10M20 10v4"/>',
  'send': '<path d="M12 19V5M6 11l6-6 6 6"/>',
  'mic':
      '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21"/>',
  'close': '<path d="M6 6l12 12M18 6L6 18"/>',
  'bulb':
      '<circle cx="12" cy="10" r="5.5"/><path d="M9.5 17.5h5M10.5 21h3"/>',
  'quiz':
      '<rect x="4" y="4" width="16" height="16" rx="4"/><path d="M9.5 9.5C9.5 7 14.5 7 14.5 9.5C14.5 11.5 12 11.5 12 13.5M12 16.5v.01"/>',
  'calc':
      '<rect x="5" y="3" width="14" height="18" rx="3"/><path d="M8 7h8M8 12h2M14 12h2M8 16h2M14 16h2"/>',
  'copy':
      '<rect x="9" y="9" width="11" height="11" rx="3"/><path d="M15 9V7a3 3 0 0 0-3-3H7a3 3 0 0 0-3 3v5a3 3 0 0 0 3 3h2"/>',
};

class ZaIco extends StatelessWidget {
  final String n;
  final Color color;
  final double size;
  const ZaIco(this.n,
      {super.key, this.color = const Color(0xFF10273D), this.size = 24});

  @override
  Widget build(BuildContext context) {
    final body = _kIco[n] ?? _kIco['plus']!;
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">$body</svg>';
    return SvgPicture.string(svg,
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn));
  }
}
