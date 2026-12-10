// Pieces of the app's result screens (Figma E8 "You're in", E9 "Request
// sent"): the two-button sticky foot, label/value rows, an outlined card and
// the "What happens next" steps.
import 'dart:ui' show ImageFilter;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// The sticky foot with one or two stacked buttons (ink, then ghost).
class MoaStickyActions extends StatelessWidget {
  const MoaStickyActions({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    this.secondaryLabel,
    this.onSecondary,
    this.primaryKey,
    this.secondaryKey,
    this.bottomInset,
    this.above = const [],
    this.primaryIcon,
    this.backLabel,
    this.onBack,
    this.secondaryIcon,
    this.sideBySide = false,
    this.secondaryHug = false,
    this.solidInDark = false,
  });

  final MoaIcons? primaryIcon;

  /// A ghost button that hugs its label, left of the primary (E16/E17 Back).
  /// The secondary button's icon, and both buttons on one row (T3: Add to
  /// wallet | Download), each half the width.
  final MoaIcons? secondaryIcon;
  final bool sideBySide;

  /// Side by side, the secondary at its own width (T9's LINKEDIN).
  final bool secondaryHug;

  /// T3 dark draws the foot solid over the teal page (light stays 90%).
  final bool solidInDark;

  final String? backLabel;
  final VoidCallback? onBack;

  /// Rows over the buttons, 12 apart (E11's "I agree" box).
  final List<Widget> above;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Key? primaryKey;
  final Key? secondaryKey;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bottom = (bottomInset ?? MediaQuery.viewPaddingOf(context).bottom) + MoaSpace.s12;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16, bottom),
          decoration: BoxDecoration(
            color: c.bg.withValues(alpha: solidInDark && Theme.of(context).brightness == Brightness.dark ? 1 : 0.9),
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final a in above) ...[a, const SizedBox(height: MoaSpace.s12)],
            if (sideBySide && secondaryLabel != null)
              Row(children: [
                Expanded(
                  child: MoaButton(
                      key: primaryKey,
                      label: primaryLabel,
                      icon: primaryIcon,
                      variant: MoaButtonVariant.ink,
                      expand: true,
                      onPressed: onPrimary),
                ),
                const SizedBox(width: MoaSpace.s8),
                if (secondaryHug)
                  MoaButton(
                      key: secondaryKey,
                      label: secondaryLabel!,
                      icon: secondaryIcon,
                      variant: MoaButtonVariant.ghost,
                      onPressed: onSecondary)
                else
                  Expanded(
                    child: MoaButton(
                        key: secondaryKey,
                        label: secondaryLabel!,
                        icon: secondaryIcon,
                        variant: MoaButtonVariant.ghost,
                        expand: true,
                        onPressed: onSecondary),
                  ),
              ])
            else if (backLabel != null)
              Row(children: [
                MoaButton(label: backLabel!, variant: MoaButtonVariant.ghost, onPressed: onBack),
                const SizedBox(width: MoaSpace.s10),
                Expanded(
                  child: MoaButton(
                      key: primaryKey,
                      label: primaryLabel,
                      icon: primaryIcon,
                      variant: MoaButtonVariant.ink,
                      expand: true,
                      onPressed: onPrimary),
                ),
              ])
            else
              MoaButton(
                  key: primaryKey,
                  label: primaryLabel,
                  icon: primaryIcon,
                  variant: MoaButtonVariant.ink,
                  expand: true,
                  onPressed: onPrimary),
            if (secondaryLabel != null && !sideBySide) ...[
              const SizedBox(height: MoaSpace.s8),
              MoaButton(
                  key: secondaryKey,
                  label: secondaryLabel!,
                  icon: secondaryIcon,
                  variant: MoaButtonVariant.ghost,
                  expand: true,
                  onPressed: onSecondary),
            ],
          ]),
        ),
      ),
    );
  }
}

/// A box with a 1 px ink border, 16 corners and 16 padding.
class MoaOutlinedCard extends StatelessWidget {
  const MoaOutlinedCard({super.key, required this.children, this.gap = MoaSpace.s12});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MoaSpace.s16),
      decoration: BoxDecoration(
        border: Border.all(color: context.moa.ink),
        borderRadius: BorderRadius.circular(MoaRadius.xl),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, w) in children.indexed) ...[if (i > 0) SizedBox(height: gap), w],
      ]),
    );
  }
}

/// "Ticket ........ Student pass".
class MoaKeyValueRow extends StatelessWidget {
  const MoaKeyValueRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return SizedBox(
      height: 21,
      child: Row(children: [
        Text(label, style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
        const SizedBox(width: MoaSpace.s8),
        Expanded(
          child: Text(value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MoaType.bodyStrong.copyWith(color: c.ink)),
        ),
      ]),
    );
  }
}

enum MoaStepState { done, current, todo }

/// One "What happens next" step: a 28 dot (done: accent + check; now: ring
/// + clock; later: thin ring, muted words), a title and a line.
class MoaStepRow extends StatelessWidget {
  const MoaStepRow({super.key, required this.state, required this.title, this.subtitle});

  final MoaStepState state;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final dot = switch (state) {
      MoaStepState.done => Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
          child: MoaIcon(MoaIcons.check, size: 16, color: c.onAccent),
        ),
      MoaStepState.current => Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.ink, width: 2, strokeAlign: BorderSide.strokeAlignInside)),
          child: MoaIcon(MoaIcons.clock, size: 14, color: c.ink),
        ),
      MoaStepState.todo => Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.ink, width: 1.5, strokeAlign: BorderSide.strokeAlignInside)),
        ),
    };
    final later = state == MoaStepState.todo;
    return Row(children: [
      dot,
      const SizedBox(width: MoaSpace.s12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(title, style: MoaType.labelStrong.copyWith(color: later ? c.muted : c.ink, height: 19 / 15)),
          if (subtitle != null) ...[
            const SizedBox(height: MoaSpace.s2),
            Text(subtitle!, style: MoaType.postByline.copyWith(color: c.muted)),
          ],
        ]),
      ),
    ]);
  }
}
