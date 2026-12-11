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
    this.actionKey,
    this.actions = const [],
    this.inline = false,
    this.showBack = true,
    this.android = false,
    this.background,
    this.foreground,
    this.balanced = true,
  });

  /// Without an action, a blank 44 slot on the right keeps the title in the
  /// screen's middle. Some frames (X8 Clubs) have none: the title centres
  /// in the room after the back button.
  final bool balanced;

  /// Platform=Android (E5A): 64 tall, an arrow back, the title left at 26.
  final bool android;

  /// Bar colour (default the page's bg) and its title/icon colour (default
  /// ink): T3 draws the bar on the primary teal.
  final Color? background;
  final Color? foreground;

  /// False: no back (E8's close-only bar); its slot stays empty.
  final bool showBack;

  /// Style=Inline (the event page, E1): these actions (44 px each) sit at
  /// the right; the title is centred between the back and them.
  final bool inline;
  final List<MoaAppBarIcon> actions;

  final String title;

  /// Null: the route's pop.
  final VoidCallback? onBack;
  final MoaIcons? action;
  final VoidCallback? onAction;
  final String? actionLabel;
  final Key? actionKey;

  @override
  Size get preferredSize => Size.fromHeight(android ? 64 : 44);

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bg = background ?? c.bg;
    final fg = foreground ?? c.ink;
    Widget slot(MoaIcons icon, String label, VoidCallback? onTap, {bool filled = false}) => Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox(width: 44, height: 44, child: Center(child: MoaIcon(icon, size: 24, color: fg, filled: filled))),
          ),
        );
    if (android) {
      return ColoredBox(
        color: bg,
        child: SizedBox(
          height: 64,
          child: Padding(
            padding: const EdgeInsets.only(left: MoaSpace.s4, right: MoaSpace.s8),
            child: Row(children: [
              if (showBack)
                slot(MoaIcons.arrowLeft, 'Back', onBack ?? () => Navigator.maybePop(context))
              else
                const SizedBox(width: 44),
              const SizedBox(width: MoaSpace.s4),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MoaType.cardTitle.copyWith(color: fg)),
                ),
              ),
              for (final a in actions) KeyedSubtree(key: a.key, child: slot(a.icon, a.label, a.onTap, filled: a.filled)),
              if (action != null) slot(action!, actionLabel ?? '', onAction),
            ]),
          ),
        ),
      );
    }
    return ColoredBox(
      color: bg,
      child: SizedBox(
        height: 44,
        child: Padding(
          padding: const EdgeInsets.only(left: MoaSpace.s4, right: MoaSpace.s8),
          child: Row(children: [
            if (showBack)
              slot(MoaIcons.chevronLeft, 'Back', onBack ?? () => Navigator.maybePop(context))
            else
              const SizedBox(width: 44),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title.toUpperCase(), textAlign: TextAlign.center, maxLines: 1,
                    overflow: TextOverflow.ellipsis, style: MoaType.buttonMd.copyWith(color: fg)),
              ),
            ),
            if (inline)
              for (final a in actions) KeyedSubtree(key: a.key, child: slot(a.icon, a.label, a.onTap, filled: a.filled))
            else if (action != null)
              KeyedSubtree(key: actionKey, child: slot(action!, actionLabel ?? '', onAction))
            else if (balanced)
              const SizedBox(width: 44),
          ]),
        ),
      ),
    );
  }
}

/// One action of an inline [MoaAppBar].
class MoaAppBarIcon {
  const MoaAppBarIcon({required this.icon, required this.label, this.onTap, this.key, this.filled = false});

  final MoaIcons icon;
  final String label;
  final VoidCallback? onTap;
  final Key? key;

  /// Drawn solid (a saved event's bookmark).
  final bool filled;
}
