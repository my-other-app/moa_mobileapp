// Figma DS / 14 Mobile app: Sheet Header, Radio Card and the sheet's foot
// (E3 "Choose a ticket", 535:22035).
import 'package:flutter/material.dart';

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';

/// Figma's sheet scrim: ink at 50 %.
const moaSheetScrim = Color(0x80111827);

/// The sheet's own box: 16 top corners, the page colour, a soft shadow up.
class MoaSheetFrame extends StatelessWidget {
  const MoaSheetFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.moa.bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(MoaRadius.xl)),
        boxShadow: const [BoxShadow(color: Color(0x2E000000), offset: Offset(0, -8), blurRadius: 32)],
      ),
      child: child,
    );
  }
}

/// Grabber, title (Bebas 26) over a supporting line, and a close button.
class MoaSheetHeader extends StatelessWidget {
  const MoaSheetHeader({super.key, required this.title, this.subtitle, this.onClose});

  final String title;
  final String? subtitle;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 4),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 36,
          height: 5,
          decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(32)),
        ),
        const SizedBox(height: MoaSpace.s12),
        SizedBox(
          height: 50,
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  height: 27,
                  child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: MoaType.cardTitle.copyWith(color: c.ink)),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: MoaSpace.s2),
                  SizedBox(
                    height: 21,
                    child: Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
                  ),
                ],
              ]),
            ),
            const SizedBox(width: MoaSpace.s8),
            Semantics(
              button: true,
              label: 'Close',
              child: GestureDetector(
                key: const ValueKey('sheet-close'),
                behavior: HitTestBehavior.opaque,
                onTap: onClose ?? () => Navigator.of(context).maybePop(),
                child: SizedBox(width: 44, height: 44, child: Center(child: MoaIcon(MoaIcons.x, size: 24, color: c.ink))),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// A choice as a card: radio, title + body, a trailing value (a price).
/// Chosen: primary-soft fill, 2 px primary border; otherwise 1 px line.
class MoaRadioCard extends StatelessWidget {
  const MoaRadioCard({
    super.key,
    required this.title,
    this.body,
    this.meta,
    required this.selected,
    this.onTap,
  });

  final String title;
  final String? body;
  final String? meta;
  final bool selected;

  /// Null: not choosable (sold out), drawn faded.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final card = Container(
      padding: const EdgeInsets.all(MoaSpace.s16),
      decoration: BoxDecoration(
        color: selected ? c.bgPrimarySoft : c.bg,
        border: selected ? Border.all(color: c.borderPrimary, width: 2) : Border.all(color: c.line),
        borderRadius: BorderRadius.circular(MoaRadius.xl),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.bg,
            border: selected
                ? Border.all(color: c.ink, width: 6, strokeAlign: BorderSide.strokeAlignInside)
                : Border.all(color: c.fieldLine, width: 1.5, strokeAlign: BorderSide.strokeAlignInside),
          ),
        ),
        const SizedBox(width: MoaSpace.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Figma rounds the 15/1.3 line to 19.
            Text(title, style: MoaType.postTitle.copyWith(color: c.ink, height: 19 / 15)),
            if (body != null && body!.isNotEmpty) ...[
              const SizedBox(height: MoaSpace.s2),
              Text(body!, style: MoaType.bodyRelaxed.copyWith(color: c.text)),
            ],
          ]),
        ),
        if (meta != null) ...[
          const SizedBox(width: MoaSpace.s12),
          MoaHugText(meta!, style: MoaType.postTitle.copyWith(color: c.ink)),
        ],
      ]),
    );
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      enabled: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: onTap == null && !selected ? Opacity(opacity: 0.5, child: card) : card,
      ),
    );
  }
}

/// A small note line with an info icon ("Free cancellation until …").
class MoaInfoNote extends StatelessWidget {
  const MoaInfoNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.only(top: 2), child: MoaIcon(MoaIcons.info, size: 16, color: c.muted)),
      const SizedBox(width: MoaSpace.s8),
      Expanded(child: Text(text, style: MoaType.postByline.copyWith(color: c.muted))),
    ]);
  }
}

/// The sheet's foot: a total over its line, and the action.
class MoaSheetFooter extends StatelessWidget {
  const MoaSheetFooter({
    super.key,
    this.total,
    this.totalNote,
    required this.label,
    required this.onPressed,
    this.bottomInset,
    this.buttonKey,
    this.variant = MoaButtonVariant.ink,
  });

  /// The button's look: ink (E3), primary (X9's DONE).
  final MoaButtonVariant variant;
  final String? total;
  final String? totalNote;
  final String label;
  final VoidCallback? onPressed;
  final double? bottomInset;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bottom = (bottomInset ?? MediaQuery.viewPaddingOf(context).bottom) + MoaSpace.s8;
    return Container(
      padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16, bottom),
      decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
      child: Row(children: [
        if (total != null) ...[
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            SizedBox(height: 27, child: Text(total!, style: MoaType.cardTitle.copyWith(color: c.ink))),
            if (totalNote != null)
              SizedBox(height: 20, child: Text(totalNote!, style: MoaType.postByline.copyWith(color: c.muted))),
          ]),
          const SizedBox(width: MoaSpace.s12),
        ],
        Expanded(
          child: MoaButton(
            key: buttonKey,
            label: label,
            variant: variant,
            expand: true,
            onPressed: onPressed,
          ),
        ),
      ]),
    );
  }
}

/// A one-line text in a box of whole pixels, as Figma rounds a hug-width
/// box up: the text beside it wraps where Figma's does.
class MoaHugText extends StatelessWidget {
  const MoaHugText(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return SizedBox(width: width, child: Text(text, maxLines: 1, softWrap: false, style: style));
  }
}
