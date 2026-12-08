import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_icon.dart';

/// Figma "Mobile Button" (516:3759): Style × Size × State.
enum MoaButtonVariant { primary, onDark, ghost, ink, danger }

enum MoaButtonSize { md, sm }

/// Visual state a golden can pin; live buttons work it out themselves.
enum MoaControlState { normal, hover, focus }

class MoaButton extends StatefulWidget {
  const MoaButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = MoaButtonVariant.primary,
    this.size = MoaButtonSize.md,
    this.icon,
    this.expand = false,
    this.debugState,
  });

  final String label;

  /// Null = disabled (drawn at 55% like Figma's Disabled state).
  final VoidCallback? onPressed;
  final MoaButtonVariant variant;
  final MoaButtonSize size;
  final MoaIcons? icon;

  /// Fill the width it is given (Figma's "fill container").
  final bool expand;

  /// Pins hover/focus for goldens.
  final MoaControlState? debugState;

  @override
  State<MoaButton> createState() => _MoaButtonState();
}

class _MoaButtonState extends State<MoaButton> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final s = context.moaShadows;
    final md = widget.size == MoaButtonSize.md;
    final state = widget.debugState ??
        (_pressed ? MoaControlState.hover : _focused ? MoaControlState.focus : MoaControlState.normal);
    final hover = state == MoaControlState.hover;

    final (Color bg, Color fg, Color? line) = switch (widget.variant) {
      MoaButtonVariant.primary => (hover ? c.primaryHover : c.accent, c.onAccent, c.borderPrimary),
      MoaButtonVariant.onDark => (hover ? c.primaryHover : c.accent, c.onAccent, null),
      MoaButtonVariant.ghost => (hover ? c.sunken : c.bg, c.ink, c.line),
      MoaButtonVariant.ink => (c.buttonInk, c.onButtonInk, null),
      MoaButtonVariant.danger => (c.vfBadInk, c.bg, null),
    };

    final label = Text(
      widget.label,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: (md ? MoaType.buttonMd : MoaType.buttonSm).copyWith(color: fg),
    );
    final body = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          MoaIcon(widget.icon!, size: md ? 18 : 16, color: fg),
          const SizedBox(width: MoaSpace.s8),
        ],
        Flexible(child: label),
      ],
    );

    Widget button = Container(
      constraints: BoxConstraints(minHeight: md ? 44 : 36),
      padding: md ? const EdgeInsets.fromLTRB(20, 10, 20, 8) : const EdgeInsets.fromLTRB(14, 8, 14, 6),
      decoration: BoxDecoration(
        color: bg,
        border: line == null ? null : Border.all(color: line),
        borderRadius: BorderRadius.circular(MoaRadius.md),
        boxShadow: state == MoaControlState.focus ? s.focusRing : null,
      ),
      child: body,
    );
    if (widget.onPressed == null) button = Opacity(opacity: 0.55, child: button);

    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      label: widget.label,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: widget.onPressed != null,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onPressed?.call()),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.onPressed == null ? null : (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: button,
        ),
      ),
    );
  }
}
