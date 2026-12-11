// Where the lists are about (Figma X9 "Location sheet", 522:20604 / dark
// 522:20715): the sheet from 184 px, SHOW EVENTS NEAR, "Use my current
// location", one row per place (the picked one lime with a check), DONE.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:flutter/material.dart';

/// One place in the sheet.
typedef LocationOptionData = ({Key? key, MoaIcons icon, String title, String detail, bool selected, VoidCallback onTap});

/// X9's "Use my current location": a lime 34 px well with the arrow, the
/// title and "Only while you use the app"; 12 above, 16 below.
class LocationCurrentRow extends StatelessWidget {
  const LocationCurrentRow({
    super.key,
    required this.onTap,
    this.title = 'Use my current location',
    this.detail = 'Only while you use the app',
  });

  final VoidCallback onTap;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: '$title. $detail',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(top: MoaSpace.s12, bottom: MoaSpace.s16),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.md)),
              child: MoaIcon(MoaIcons.navigation, size: 18, color: c.onAccent),
            ),
            const SizedBox(width: MoaSpace.s12),
            Expanded(child: _Lines(title: title, detail: detail, ink: c.ink, muted: c.muted)),
          ]),
        ),
      ),
    );
  }
}

/// A 65 px place row: icon, title over detail, a check when picked (lime).
class LocationOptionRow extends StatelessWidget {
  const LocationOptionRow({super.key, required this.option});

  final LocationOptionData option;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final o = option;
    final ink = o.selected ? c.onAccent : c.ink;
    final muted = o.selected ? c.onAccent : c.muted;
    return Semantics(
      button: true,
      selected: o.selected,
      label: '${o.title}. ${o.detail}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: o.onTap,
        child: Container(
          height: 65,
          padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s12),
          decoration: o.selected
              ? BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.md))
              : null,
          child: Row(children: [
            MoaIcon(o.icon, size: 18, color: o.selected ? ink : muted),
            const SizedBox(width: MoaSpace.s12),
            Expanded(child: _Lines(title: o.title, detail: o.detail, ink: ink, muted: muted)),
            if (o.selected) ...[
              const SizedBox(width: MoaSpace.s12),
              MoaIcon(MoaIcons.check, size: 18, color: ink),
            ],
          ]),
        ),
      ),
    );
  }
}

class _Lines extends StatelessWidget {
  const _Lines({required this.title, required this.detail, required this.ink, required this.muted});

  final String title;
  final String detail;
  final Color ink;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      // Figma's boxes: 19 and 20 tall (41 with the gap).
      SizedBox(
        height: 19,
        child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.labelStrong.copyWith(color: ink)),
      ),
      const SizedBox(height: MoaSpace.s2),
      SizedBox(
        height: 20,
        child: Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.postByline.copyWith(color: muted)),
      ),
    ]);
  }
}

/// The sheet: header, the current-location row, the places scrolling, DONE.
class LocationSheetView extends StatelessWidget {
  const LocationSheetView({
    super.key,
    required this.onCurrent,
    required this.options,
    required this.onDone,
    this.onClose,
    this.title = 'Show events near',
    this.subtitle = 'We use this to sort what’s on',
    this.bottomInset,
    this.controller,
  });

  final VoidCallback? onCurrent;
  final List<LocationOptionData> options;
  final VoidCallback? onDone;
  final VoidCallback? onClose;
  final String title;
  final String subtitle;
  final double? bottomInset;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return MoaSheetFrame(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Figma X9 draws a grabber over the header's own (8 down, 36x5).
        Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(3)),
            ),
          ),
        ),
        MoaSheetHeader(title: title, subtitle: subtitle, onClose: onClose),
        Expanded(
          child: ListView(
            key: const ValueKey('discover-where-sheet'),
            controller: controller,
            padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s4, MoaSpace.s16, MoaSpace.s16),
            children: [
              if (onCurrent != null) LocationCurrentRow(key: const ValueKey('discover-where-current'), onTap: onCurrent!),
              for (final o in options) LocationOptionRow(key: o.key, option: o),
            ],
          ),
        ),
        MoaSheetFooter(
          label: 'Done',
          variant: MoaButtonVariant.primary,
          buttonKey: const ValueKey('discover-where-done'),
          onPressed: onDone,
          bottomInset: bottomInset,
        ),
      ]),
    );
  }
}
