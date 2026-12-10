import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// A 44 px square icon button (X3's back and filters), with an optional
/// badge dot (9x9 with a 2 px page-coloured ring inside it).
class MoaSquareIconButton extends StatelessWidget {
  const MoaSquareIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.badge = false,
  });

  final MoaIcons icon;
  final VoidCallback? onTap;
  final String semanticLabel;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(children: [
            Positioned(left: 10, top: 10, child: MoaIcon(icon, size: 24, color: c.ink)),
            if (badge)
              Positioned(
                left: 28,
                top: 8,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: c.badge,
                    shape: BoxShape.circle,
                    border: Border.all(color: c.bg, width: 2),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Find events' head (Figma X3 "search row"): back, the search, filters
/// (dotted when any is on).
class FindEventsSearchRow extends StatelessWidget {
  const FindEventsSearchRow({
    super.key,
    required this.search,
    required this.onBack,
    required this.onFilters,
    this.filtersOn = false,
    this.backKey,
    this.filtersKey,
  });

  final Widget search;
  final VoidCallback? onBack;
  final VoidCallback? onFilters;
  final bool filtersOn;
  final Key? backKey;
  final Key? filtersKey;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(children: [
        MoaSquareIconButton(key: backKey, icon: MoaIcons.arrowLeft, onTap: onBack, semanticLabel: 'Back'),
        const SizedBox(width: MoaSpace.s12),
        Expanded(child: search),
        const SizedBox(width: MoaSpace.s12),
        MoaSquareIconButton(
          key: filtersKey,
          icon: MoaIcons.slidersHorizontal,
          onTap: onFilters,
          semanticLabel: filtersOn ? 'Filters, some on' : 'Filters',
          badge: filtersOn,
        ),
      ]),
    );
  }
}

/// "Clear" beside the active filters (underlined, chip label).
class MoaClearLink extends StatelessWidget {
  const MoaClearLink({super.key, required this.onTap, this.label = 'Clear'});

  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Text(label,
              style: MoaType.chipLabel.copyWith(
                  color: c.ink, decoration: TextDecoration.underline, decorationColor: c.ink)),
        ),
      ),
    );
  }
}

/// "14 results" and the order ("Soonest first ⌄").
class FindEventsMeta extends StatelessWidget {
  const FindEventsMeta({super.key, required this.count, this.countKey, required this.sort});

  final String count;
  final Key? countKey;

  /// The order's trigger (a menu around [FindEventsSortLabel]).
  final Widget sort;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return SizedBox(
      height: 21,
      child: Row(children: [
        Expanded(
          child: Text(count, key: countKey, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
        ),
        sort,
      ]),
    );
  }
}

class FindEventsSortLabel extends StatelessWidget {
  const FindEventsSortLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(label, style: MoaType.chipLabel.copyWith(color: c.ink)),
      const SizedBox(width: MoaSpace.s4),
      MoaIcon(MoaIcons.chevronDown, size: 16, color: c.ink),
    ]);
  }
}

/// Event rows with Figma's 16 / hairline / 16 between them.
List<Widget> moaRowsWithDividers(BuildContext context, List<Widget> rows) {
  final c = context.moa;
  return [
    for (var i = 0; i < rows.length; i++) ...[
      if (i > 0) ...[
        const SizedBox(height: MoaSpace.s16),
        Container(height: 1, color: c.line),
      ],
      if (i > 0) const SizedBox(height: MoaSpace.s16),
      rows[i],
    ],
  ];
}
