// No results, relax filters (Figma X5 522:20917, dark 522:21118), 393x1173,
// with Figma's copy. Posters are data (masked); the status bar is system.
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/discover/presentation/redesign/no_results_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget noResults() => Builder(builder: (context) {
      final c = context.moa;
      MoaEventRow row(String club, String title, String date, String place, String price) => MoaEventRow(
            thumb: ColoredBox(color: c.sunken),
            club: club,
            title: title,
            date: date,
            place: place,
            price: price,
            saved: false,
            onSave: _noop,
          );
      return SizedBox(
        width: 393,
        height: 1173,
        child: Stack(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 54 + 8), // iOS status bar (system; masked)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FindEventsSearchRow(
                onBack: _noop,
                onFilters: _noop,
                filtersOn: true,
                search: MoaSearchField(
                    controller: TextEditingController(text: 'robotics hackathon'), debugFocused: false),
              ),
            ),
            const SizedBox(height: 20),
            const MoaRail(height: 38, gap: 8, children: [
              MoaChip(label: 'Kochi', selected: true, onTap: _noop),
              MoaChip(label: 'This weekend', selected: true, onTap: _noop),
              MoaChip(label: 'Free', selected: true, onTap: _noop),
            ]),
            const SizedBox(height: 20),
            Expanded(
              child: ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  const NoResultsBlock(
                    body: 'No robotics hackathons in Kochi this weekend that are free. Try widening one of these:',
                    relaxes: [
                      NoResultsRelax(label: 'Any price', count: '2 events', onTap: _noop),
                      NoResultsRelax(label: 'Any date in December', count: '4 events', onTap: _noop),
                      NoResultsRelax(label: 'All of Kerala', count: '7 events', onTap: _noop),
                    ],
                    onNotify: _noop,
                  ),
                  const SizedBox(height: 20),
                  const CloseMatchesHead(),
                  const SizedBox(height: 16),
                  ...moaRowsWithDividers(context, [
                    row('IEEE CET', 'Hardware Hack Night', 'Wed 9 Dec · 18:00', 'CET Electronics Lab', 'FREE'),
                    row('Robocet', 'Robotics Expo 2026', 'Sat 19 Dec · 10:00', 'CET Main Ground', '₹99'),
                  ]),
                ],
              ),
            ),
          ]),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MoaTabBar(
              current: MoaTab.explore,
              onSelect: (_) {},
              debugShowHomeIndicator: true,
              platform: TargetPlatform.iOS,
            ),
          ),
        ]),
      );
    });

void main() {
  goldenBoth('screen-X5-no-results', const Size(393, 1173), noResults, fill: true);
}
