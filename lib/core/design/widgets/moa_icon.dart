import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../moa_theme.dart';

/// Lucide-style 24 px icons from the Figma design system (2 px round stroke),
/// exported to assets/icons/ds/.
enum MoaIcons { home, compass, ticket, users, user, check, search, clock, navigation }

class MoaIcon extends StatelessWidget {
  const MoaIcon(this.icon, {super.key, this.size = 24, this.color});

  final MoaIcons icon;
  final double size;

  /// Defaults to the ambient [IconTheme] colour, then the ink token.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? context.moa.ink;
    return SvgPicture.asset(
      'assets/icons/ds/${icon.name}.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
    );
  }
}
