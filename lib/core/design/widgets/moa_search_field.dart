import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../moa_theme.dart';
import 'moa_icon.dart';

/// Figma "Mobile Search Bar" (516:3856): 42 tall, sunken fill and field border;
/// on focus a surface fill and ink border. The "Search" action is optional
/// (Home's bar has none).
class MoaSearchField extends StatefulWidget {
  const MoaSearchField({
    super.key,
    this.hint = 'Search events, clubs',
    this.controller,
    this.onSubmitted,
    this.onChanged,
    this.actionLabel,
    this.onAction,
    this.readOnly = false,
    this.onTap,
    this.debugFocused,
    this.autofocus = false,
    this.maxLength,
    this.focusNode,
  });

  final bool autofocus;

  /// The longest text the field takes (no counter shown).
  final int? maxLength;

  final String hint;
  final TextEditingController? controller;
  final ValueChanged<String>? onSubmitted;

  /// Each keystroke (a list filtered as you type).
  final ValueChanged<String>? onChanged;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Home's bar only opens search: read-only with [onTap].
  final bool readOnly;
  final VoidCallback? onTap;
  final bool? debugFocused;

  /// The field's focus, for a screen that changes while it is typed in
  /// (X2); the field keeps its own otherwise.
  final FocusNode? focusNode;

  @override
  State<MoaSearchField> createState() => _MoaSearchFieldState();
}

class _MoaSearchFieldState extends State<MoaSearchField> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  void _changed() => setState(() {});

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(MoaSearchField old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      (old.focusNode ?? _own)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final focused = widget.debugFocused ?? _focus.hasFocus;
    return Container(
      height: 42,
      padding: const EdgeInsets.only(left: MoaSpace.s14, right: MoaSpace.s6),
      decoration: BoxDecoration(
        color: focused ? c.bg : c.sunken,
        border: Border.all(color: focused ? c.ink : c.fieldLine),
        borderRadius: BorderRadius.circular(MoaRadius.md),
      ),
      child: Row(
        children: [
          MoaIcon(MoaIcons.search, size: 18, color: c.muted),
          const SizedBox(width: MoaSpace.s8),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _focus,
              readOnly: widget.readOnly,
              autofocus: widget.autofocus,
              inputFormatters: widget.maxLength == null ? null : [LengthLimitingTextInputFormatter(widget.maxLength)],
              onTap: widget.onTap,
              onSubmitted: widget.onSubmitted,
              onChanged: widget.onChanged,
              textInputAction: TextInputAction.search,
              style: MoaType.fieldValue.copyWith(color: c.ink),
              cursorColor: c.ink,
              // Every border and fill off: the Container above is the field.
              decoration: InputDecoration(
                isCollapsed: true,
                filled: false,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                hintText: widget.hint,
                hintStyle: MoaType.fieldValue.copyWith(color: c.text),
              ),
            ),
          ),
          if (widget.actionLabel != null) ...[
            const SizedBox(width: MoaSpace.s8),
            GestureDetector(
              onTap: widget.onAction,
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: focused ? c.line : null,
                  borderRadius: BorderRadius.circular(MoaRadius.sm),
                ),
                child: Text(widget.actionLabel!, style: MoaType.chipLabel.copyWith(color: c.ink)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
