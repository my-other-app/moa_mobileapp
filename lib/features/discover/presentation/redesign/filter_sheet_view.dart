import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:flutter/material.dart';

/// One chip in a filter section.
typedef FilterChipData = ({Key? key, String label, bool selected, VoidCallback onTap});

/// A titled group of chips (Figma X4 "WHEN", "PRICE", "HOW", "TOPIC"): the
/// label, 10 px, the chips wrapped 8 apart.
class FilterChipSection extends StatelessWidget {
  const FilterChipSection({super.key, required this.title, required this.chips});

  final String title;
  final List<FilterChipData> chips;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(title.toUpperCase(), style: MoaType.cardKicker.copyWith(color: c.muted)),
      const SizedBox(height: MoaSpace.s10),
      Wrap(spacing: MoaSpace.s8, runSpacing: MoaSpace.s8, children: [
        for (final chip in chips)
          MoaChip(key: chip.key, label: chip.label, selected: chip.selected, onTap: chip.onTap),
      ]),
    ]);
  }
}

/// X4's DISTANCE: the label and the choice ("Within 25 km of CET"), a
/// stepped slider and the stops' names under it, spread edge to edge.
class FilterDistance extends StatelessWidget {
  const FilterDistance({
    super.key,
    required this.summary,
    required this.stops,
    required this.index,
    required this.onChanged,
  });

  final String summary;

  /// Each stop's name ("5 km", ..., "Kerala"), left to right.
  final List<String> stops;
  final int index;
  final ValueChanged<int> onChanged;

  /// Where stop [i] of [n] sits along the track: Figma puts 25 km of four
  /// at 144 of 361 px; the ends at the ends.
  static double fractionOf(int i, int n) {
    if (n <= 1) return 0;
    if (n == 4) return const [0.0, 144 / 361, 0.7, 1.0][i];
    return i / (n - 1);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        height: 20,
        child: Row(children: [
          Text('DISTANCE', style: MoaType.cardKicker.copyWith(color: c.muted)),
          const SizedBox(width: MoaSpace.s12),
          Expanded(
            child: Text(summary,
                key: const ValueKey('filter-distance-summary'),
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MoaType.chipLabel.copyWith(color: c.ink)),
          ),
        ]),
      ),
      const SizedBox(height: MoaSpace.s10),
      LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        final x = fractionOf(index, stops.length) * w;
        int nearest(double dx) {
          var best = 0;
          for (var i = 1; i < stops.length; i++) {
            if ((fractionOf(i, stops.length) * w - dx).abs() < (fractionOf(best, stops.length) * w - dx).abs()) {
              best = i;
            }
          }
          return best;
        }

        return Semantics(
          slider: true,
          label: 'Distance',
          value: stops[index],
          increasedValue: index < stops.length - 1 ? stops[index + 1] : null,
          decreasedValue: index > 0 ? stops[index - 1] : null,
          onIncrease: index < stops.length - 1 ? () => onChanged(index + 1) : null,
          onDecrease: index > 0 ? () => onChanged(index - 1) : null,
          child: GestureDetector(
            key: const ValueKey('filter-distance-slider'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => onChanged(nearest(d.localPosition.dx)),
            onHorizontalDragUpdate: (d) {
              final i = nearest(d.localPosition.dx);
              if (i != index) onChanged(i);
            },
            child: SizedBox(
              height: 24,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 10,
                  height: 4,
                  child: DecoratedBox(
                      decoration: BoxDecoration(color: c.line, borderRadius: BorderRadius.circular(2))),
                ),
                Positioned(
                  left: 0,
                  width: x,
                  top: 10,
                  height: 4,
                  child: DecoratedBox(
                      decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(2))),
                ),
                Positioned(
                  left: x - 12,
                  top: 0,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: c.accent,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.ink, width: 1.5),
                      boxShadow: const [BoxShadow(color: Color(0x26000000), offset: Offset(0, 2), blurRadius: 6)],
                    ),
                  ),
                ),
              ]),
            ),
          ),
        );
      }),
      const SizedBox(height: MoaSpace.s10),
      SizedBox(
        height: 20,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final s in stops)
            Flexible(
              child: Text(s,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.postByline.copyWith(color: c.muted)),
            ),
        ]),
      ),
    ]);
  }
}

/// Figma X4 "Filters" sheet: the header ("Showing 14 events"), the
/// sections scrolling 16 apart, and a foot with RESET and SHOW N EVENTS.
class FilterSheetView extends StatelessWidget {
  const FilterSheetView({
    super.key,
    required this.subtitle,
    required this.sections,
    required this.showLabel,
    required this.onShow,
    required this.onReset,
    this.onClose,
    this.bottomInset,
    this.controller,
  });

  final String? subtitle;
  final List<Widget> sections;
  final String showLabel;
  final VoidCallback? onShow;
  final VoidCallback? onReset;
  final VoidCallback? onClose;

  /// Under the buttons (the home indicator); defaults to the view's.
  final double? bottomInset;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bottom = (bottomInset ?? MediaQuery.viewPaddingOf(context).bottom) + MoaSpace.s8;
    return MoaSheetFrame(
      // The sheet fills the height it is given (Figma: from 110 px down);
      // the sections scroll between the header and the foot.
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Figma's sheet keeps 14 px over its header's grabber row.
        const SizedBox(height: 14),
        MoaSheetHeader(title: 'Filters', subtitle: subtitle, onClose: onClose),
        Expanded(
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s4, MoaSpace.s16, MoaSpace.s16),
            children: [
              for (var i = 0; i < sections.length; i++) ...[
                if (i > 0) const SizedBox(height: MoaSpace.s16),
                sections[i],
              ],
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16, bottom),
          decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
          child: Row(children: [
            MoaButton(
              key: const ValueKey('sheet-clear'),
              label: 'Reset',
              variant: MoaButtonVariant.ghost,
              onPressed: onReset,
            ),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: MoaButton(
                key: const ValueKey('sheet-apply'),
                label: showLabel,
                expand: true,
                onPressed: onShow,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
