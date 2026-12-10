import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../moa_theme.dart';
import 'moa_icon_paths.dart';

/// Lucide-style icons from the Figma design system (24 px grid, 2 px round
/// stroke). Figma keeps the stroke at 2 px when an icon is drawn at 16, 18 or
/// 22, so the stroke is scaled back here rather than shrinking with the icon.
enum MoaIcons {
  home,
  compass,
  ticket,
  users,
  user,
  check,
  search,
  clock,
  navigation,
  bell,
  share,
  externalLink,
  mapPin,
  chevronDown,
  chevronRight,
  calendar,
  sofa,
  video,
  chevronLeft,
  settings,
  award,
  megaphone,
  userPlus,
  trophy,
  bookmark,
  fileText,
  message,
  x,
  info,
  qrCode,
  send,
  graduationCap,
  shieldCheck,
  camera,
  smartphone,
  wallet,
  creditCard,
  building,
  lock,
  arrowLeft,
  xCircle,
  download,
  mic,
  plus,
  eyeOff,
  sun,
  moreVertical,
  checkCircle,
  wifiOff,
}

class MoaIcon extends StatelessWidget {
  const MoaIcon(this.icon, {super.key, this.size = 24, this.color, this.strokeWidth = 2, this.filled = false});

  final MoaIcons icon;
  final double size;

  /// Defaults to the ambient [IconTheme] colour, then the ink token.
  final Color? color;

  /// On-screen stroke width in logical pixels.
  final double strokeWidth;

  /// Paints the shape solid too (a saved bookmark).
  final bool filled;

  static String svgFor(MoaIcons icon, {double size = 24, double strokeWidth = 2, bool filled = false}) {
    final w = (strokeWidth * 24 / size).toStringAsFixed(3);
    final paths = moaIconPaths[icon.name]!
        .map((d) => '<path d="$d" stroke-width="$w" stroke-linecap="round" '
            'stroke-linejoin="round" stroke="#000"${filled ? ' fill="#000"' : ''}/>')
        .join();
    return '<svg width="24" height="24" viewBox="0 0 24 24" fill="none" '
        'xmlns="http://www.w3.org/2000/svg">$paths</svg>';
  }

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? context.moa.ink;
    return SvgPicture.string(
      svgFor(icon, size: size, strokeWidth: strokeWidth, filled: filled),
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
    );
  }
}
