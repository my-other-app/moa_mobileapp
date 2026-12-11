// Filters sheet (Figma X4 522:20373, dark 522:20546), 393x852, with
// Figma's copy. Explore behind the scrim is masked (another screen); the
// gesture bar is system.
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/discover/presentation/redesign/filter_sheet_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

List<FilterChipData> _chips(List<String> labels, Set<String> on) => [
      for (final l in labels) (key: null, label: l, selected: on.contains(l), onTap: _noop),
    ];

Widget filterSheet() => SizedBox(
      width: 393,
      height: 852,
      child: Stack(children: [
        const Positioned.fill(child: ColoredBox(color: moaSheetScrim)),
        Positioned(
          left: 0,
          right: 0,
          top: 110,
          bottom: 0,
          child: FilterSheetView(
            subtitle: 'Showing 14 events',
            bottomInset: 34,
            sections: [
              FilterChipSection(
                  title: 'When',
                  chips: _chips(['Today', 'Tomorrow', 'This weekend', 'This month', 'Pick dates'], {'This weekend'})),
              FilterChipSection(title: 'Price', chips: _chips(['Any', 'Free', 'Paid'], {'Any'})),
              FilterChipSection(title: 'How', chips: _chips(['In person', 'Online'], {'In person'})),
              FilterChipSection(
                  title: 'Topic',
                  chips: _chips(['Development', 'AI & ML', 'Design', 'Startups', 'Deep Tech', 'Cultural'],
                      {'Development', 'AI & ML'})),
              FilterDistance(
                summary: 'Within 25 km of CET',
                stops: const ['5 km', '25 km', '50 km', 'Kerala'],
                index: 1,
                onChanged: (_) {},
              ),
            ],
            showLabel: 'Show 14 events',
            onShow: _noop,
            onReset: _noop,
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-X4-filters', const Size(393, 852), filterSheet);
}
