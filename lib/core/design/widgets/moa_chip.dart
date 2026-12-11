import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_button.dart' show MoaControlState;
import 'moa_icon.dart';
import 'moa_sheet.dart' show MoaHugText;

/// Figma "Mobile Chip" (516:3878): 38 tall, ink border, lime when selected
/// with a check; optional count.
class MoaChip extends StatelessWidget {
  const MoaChip({
    super.key,
    required this.label,
    this.selected = false,
    this.count,
    this.onTap,
    this.enabled = true,
    this.debugState,
    this.emoji,
  });

  final String label;

  /// Drawn before the label in a box one font size wide (Figma's emoji
  /// advance), so the chip is as wide whatever emoji font a phone has.
  final String? emoji;
  final bool selected;
  final String? count;
  final VoidCallback? onTap;
  final bool enabled;
  final MoaControlState? debugState;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final fg = selected ? c.onAccent : c.ink;
    Widget chip = Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s14),
      decoration: BoxDecoration(
        color: selected ? c.accent : c.bg,
        border: Border.all(color: c.ink),
        borderRadius: BorderRadius.circular(MoaRadius.md),
        boxShadow: debugState == MoaControlState.focus ? context.moaShadows.focusRing : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected) ...[
            MoaIcon(MoaIcons.check, size: 16, color: c.onAccent),
            const SizedBox(width: MoaSpace.s6),
          ],
          if (emoji != null && emoji!.isNotEmpty)
            SizedBox(
              width: MoaType.chipLabel.fontSize,
              child: OverflowBox(
                maxWidth: double.infinity,
                child: Text(emoji!, maxLines: 1, softWrap: false, style: MoaType.chipLabel.copyWith(color: fg)),
              ),
            ),
          // Figma hugs the label to whole pixels.
          MoaHugText(emoji != null && emoji!.isNotEmpty ? ' $label' : label,
              style: MoaType.chipLabel.copyWith(color: fg)),
          if (count != null) ...[
            const SizedBox(width: MoaSpace.s6),
            Text(count!, style: MoaType.chipCount.copyWith(color: c.muted)),
          ],
        ],
      ),
    );
    if (!enabled) chip = Opacity(opacity: 0.55, child: chip);
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: GestureDetector(onTap: enabled ? onTap : null, child: chip),
    );
  }
}
