// Pieces of the app's form screens (Figma E4 "Registration — questions",
// E11 "Participant guidelines"): the step header with its progress bar, the
// field label, the text field (DS "Text Field" 43:398), a row of choice chips
// and the accent page with the grass strip under its sticky button.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// DM Sans SemiBold 14/20: a field's label.
const moaFieldLabel = TextStyle(
  fontFamily: MoaFonts.sans,
  fontFamilyFallback: ['MoaSymbols'],
  fontSize: 14,
  height: 20 / 14,
  fontWeight: FontWeight.w600,
  leadingDistribution: TextLeadingDistribution.even,
  fontVariations: [FontVariation('opsz', 14.0), FontVariation('wght', 600)],
);

/// DM Sans SemiBold 12/1.3: the step header's label.
const moaStepLabel = TextStyle(
  fontFamily: MoaFonts.sans,
  fontFamilyFallback: ['MoaSymbols'],
  fontSize: 12,
  height: 1.3,
  fontWeight: FontWeight.w600,
  leadingDistribution: TextLeadingDistribution.even,
  fontVariations: [FontVariation('opsz', 12.0), FontVariation('wght', 600)],
);

/// DM Sans 13/1.5: a field's helper or error line.
const moaHelper = TextStyle(
  fontFamily: MoaFonts.sans,
  fontFamilyFallback: ['MoaSymbols'],
  fontSize: 13,
  height: 1.5,
  fontWeight: FontWeight.w400,
  leadingDistribution: TextLeadingDistribution.even,
  fontVariations: [FontVariation('opsz', 13.0), FontVariation('wght', 400)],
);

/// The accent page of a form flow: lime in light, the surface in dark.
Color moaFormPageColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? context.moa.bg : context.moa.accent;

/// Back, the "Onboarding Progress" segments and "Step 2 of 3 · Questions".
/// [of] below 2 draws no segments (a one-step form).
class MoaStepHeader extends StatelessWidget {
  const MoaStepHeader({super.key, required this.step, required this.of, required this.label, this.onBack});

  final int step;
  final int of;
  final String label;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 56,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Semantics(
          button: true,
          label: 'Back',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onBack ?? () => Navigator.maybePop(context),
            child: SizedBox(
                width: 44, height: 44, child: Center(child: MoaIcon(MoaIcons.chevronLeft, size: 24, color: c.ink))),
          ),
        ),
        const SizedBox(width: MoaSpace.s12),
        if (of > 1) ...[
          Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Semantics(
              label: 'Step $step of $of',
              excludeSemantics: true,
              child: SizedBox(
                width: 155,
                child: Row(children: [
                  for (var i = 1; i <= of; i++) ...[
                    if (i > 1) const SizedBox(width: MoaSpace.s8),
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= step ? c.linkText : (dark ? c.ink : c.bg),
                          borderRadius: BorderRadius.circular(MoaRadius.sm),
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
          ),
          const SizedBox(width: MoaSpace.s12),
        ],
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(label,
                textAlign: of > 1 ? TextAlign.right : TextAlign.left,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: moaStepLabel.copyWith(color: c.ink)),
          ),
        ),
      ]),
    );
  }
}

/// A field's label, with "(optional)" when it need not be answered.
class MoaFieldLabel extends StatelessWidget {
  const MoaFieldLabel(this.label, {super.key, this.optional = false});

  final String label;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final text = optional ? '$label (optional)' : label;
    return Text(text, semanticsLabel: optional ? text : '$label, required',
        style: moaFieldLabel.copyWith(color: context.moa.ink));
  }
}

/// The input decoration of DS "Text Field": 52 tall, surface fill, the
/// field line at 1 px, radius 8, 14 px in; an optional 20 px leading icon.
InputDecoration moaInputDecoration(BuildContext context,
    {String? hint, MoaIcons? icon, Widget? suffix, String? errorText}) {
  final c = context.moa;
  OutlineInputBorder line(Color color, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(MoaRadius.md),
        borderSide: BorderSide(color: color, width: w),
      );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: c.bg,
    hintText: hint,
    hintStyle: MoaType.lede.copyWith(color: c.muted),
    errorText: errorText,
    errorStyle: moaHelper.copyWith(color: c.textError),
    errorMaxLines: 3,
    prefixIcon: icon == null
        ? null
        : Padding(
            // 10 to the text: the decorator adds 4 after a prefix icon.
            padding: const EdgeInsets.only(left: 15, right: 6),
            child: MoaIcon(icon, size: 20, color: c.muted),
          ),
    prefixIconConstraints: const BoxConstraints(minWidth: 41, minHeight: 20),
    suffixIcon: suffix,
    contentPadding: EdgeInsets.fromLTRB(icon == null ? 11 : 0, 14, 14, 14),
    border: line(c.fieldLine),
    enabledBorder: line(c.fieldLine),
    focusedBorder: line(c.ink, 1.5),
    errorBorder: line(c.borderError),
    focusedErrorBorder: line(c.borderError, 1.5),
    disabledBorder: line(c.fieldLine),
  );
}

/// Label (gap 6) control (gap 6) helper: DS "Text Field".
class MoaTextField extends StatelessWidget {
  const MoaTextField({
    super.key,
    required this.label,
    this.optional = false,
    this.controller,
    this.initialValue,
    this.hint,
    this.helper,
    this.icon,
    this.keyboardType,
    this.maxLines = 1,
    this.minLines,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.validator,
    this.suffix,
    this.errorText,
    this.fieldKey,
    this.focusNode,
    this.inputFormatters,
  });

  final String label;
  final bool optional;
  final FocusNode? focusNode;
  final List<TextInputFormatter>? inputFormatters;
  final TextEditingController? controller;
  final String? initialValue;
  final String? hint;
  final String? helper;
  final MoaIcons? icon;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? minLines;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final FormFieldValidator<String>? validator;
  final Widget? suffix;
  final String? errorText;
  final Key? fieldKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      MoaFieldLabel(label, optional: optional),
      const SizedBox(height: MoaSpace.s6),
      TextFormField(
        key: fieldKey,
        controller: controller,
        focusNode: focusNode,
        inputFormatters: inputFormatters,
        initialValue: initialValue,
        keyboardType: keyboardType,
        maxLines: maxLines,
        minLines: minLines,
        readOnly: readOnly,
        onTap: onTap,
        onChanged: onChanged,
        validator: validator,
        cursorColor: c.ink,
        style: MoaType.lede.copyWith(color: c.ink, height: 24 / 16),
        decoration: moaInputDecoration(context, hint: hint, icon: icon, suffix: suffix),
      ),
      // A reason handed in (the server's) goes under the box, like the
      // validator's own.
      if (errorText != null) ...[
        const SizedBox(height: MoaSpace.s6),
        Text(errorText!, style: moaHelper.copyWith(color: c.textError)),
      ],
      if (helper != null) ...[
        const SizedBox(height: MoaSpace.s6),
        Text(helper!, style: moaHelper.copyWith(color: c.muted)),
      ],
    ]);
  }
}

/// A question answered by one tap: label (gap 8) chips that wrap.
class MoaChoiceChips extends StatelessWidget {
  const MoaChoiceChips({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.optional = false,
    this.errorText,
  });

  final String label;
  final List<String> options;
  final String? selected;

  /// The option tapped; the selected one again clears it.
  final ValueChanged<String?> onSelect;
  final bool optional;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      MoaFieldLabel(label, optional: optional),
      const SizedBox(height: MoaSpace.s8),
      Wrap(spacing: MoaSpace.s8, runSpacing: MoaSpace.s8, children: [
        for (final o in options)
          MoaChip(label: o, selected: o == selected, onTap: () => onSelect(o == selected ? null : o)),
      ]),
      if (errorText != null) ...[
        const SizedBox(height: MoaSpace.s6),
        Text(errorText!, style: moaHelper.copyWith(color: context.moa.textError)),
      ],
    ]);
  }
}

/// The accent page of a form step: [header] and [children] scroll (gap 18,
/// 20 in), [action] sits over the grass strip at the foot.
class MoaFormPage extends StatelessWidget {
  const MoaFormPage({
    super.key,
    required this.header,
    required this.children,
    required this.action,
    this.above = const [],
    this.bottomInset,
    this.topInset,
  });

  final Widget header;
  final List<Widget> children;
  final Widget action;

  /// Notes over the button (inside the sticky foot).
  final List<Widget> above;
  final double? bottomInset;
  final double? topInset;

  static const grassAsset = 'assets/images/grass_strip.png';

  @override
  Widget build(BuildContext context) {
    final top = topInset ?? MediaQuery.viewPaddingOf(context).top;
    final bottom = bottomInset ?? MediaQuery.viewPaddingOf(context).bottom;
    // A Material, so list tiles in the form draw their ink on it.
    return Material(
      color: moaFormPageColor(context),
      child: Stack(children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 130,
          child: ExcludeSemantics(child: Image.asset(grassAsset, fit: BoxFit.cover, alignment: Alignment.topCenter)),
        ),
        Column(children: [
          SizedBox(height: top + MoaSpace.s4),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(MoaSpace.s20, 0, MoaSpace.s20, MoaSpace.s24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                header,
                for (var i = 0; i < children.length; i++) ...[
                  const SizedBox(height: 18),
                  children[i],
                ],
              ]),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(MoaSpace.s20, MoaSpace.s12, MoaSpace.s20, bottom + 60),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final a in above) ...[a, const SizedBox(height: MoaSpace.s12)],
              action,
            ]),
          ),
        ]),
      ]),
    );
  }
}
