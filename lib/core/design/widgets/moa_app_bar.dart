import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_icon.dart';

/// Figma "App Bar" (DS / 14 Mobile app): 44 tall; a 44 px back target at 4,
/// the title (Bebas 20) centred between the back and action slots, up to
/// one 44 px action at the right (8 in).
class MoaAppBar extends StatelessWidget implements PreferredSizeWidget {
  const MoaAppBar({
    super.key,
    required this.title,
    this.onBack,
    this.action,
    this.onAction,
    this.actionLabel,
  });

  final String title;

  /// Null: the route's pop.
  final VoidCallback? onBack;
  final MoaIcons? action;
  final VoidCallback? onAction;
  final String? actionLabel;

  @override
  Size get preferredSize => const Size.fromHeight(44);

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    Widget slot(MoaIcons icon, String label, VoidCallback? onTap) => Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(width: 44, height: 44, child: Center(child: MoaIcon(icon, size: 24, color: c.ink))),
          ),
        );
    return ColoredBox(
      color: c.bg,
      child: SizedBox(
        height: 44,
        child: Padding(
          padding: const EdgeInsets.only(left: MoaSpace.s4, right: MoaSpace.s8),
          child: Row(children: [
            slot(MoaIcons.chevronLeft, 'Back', onBack ?? () => Navigator.maybePop(context)),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title.toUpperCase(), textAlign: TextAlign.center, maxLines: 1,
                    overflow: TextOverflow.ellipsis, style: MoaType.buttonMd.copyWith(color: c.ink)),
              ),
            ),
            if (action != null) slot(action!, actionLabel ?? '', onAction) else const SizedBox(width: 44),
          ]),
        ),
      ),
    );
  }
}
