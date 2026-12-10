// Search results (Figma X3 522:19789, dark 522:20037), 393x1114, with
// Figma's copy. Posters are data (masked); the status bar is system.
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
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget searchResults() => Builder(builder: (context) {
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
        height: 1114,
        child: Stack(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 54 + 8), // iOS status bar (system; masked)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FindEventsSearchRow(
                onBack: _noop,
                onFilters: _noop,
                filtersOn: true,
                search: MoaSearchField(controller: TextEditingController(text: 'hackathon'), debugFocused: false),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MoaToggleTabs(labels: const ['EVENTS · 14', 'CLUBS · 3', 'PEOPLE · 5'], selected: 0, onSelect: (_) {}),
            ),
            const SizedBox(height: 16),
            const MoaRail(height: 38, gap: 8, children: [
              MoaChip(label: 'In person', selected: true, onTap: _noop),
              MoaChip(label: 'This month', selected: true, onTap: _noop),
              MoaClearLink(onTap: _noop),
            ]),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  const FindEventsMeta(count: '14 results', sort: FindEventsSortLabel('Soonest first')),
                  const SizedBox(height: 16),
                  ...moaRowsWithDividers(context, [
                    row('IEEE CET', 'Hardware Hack Night', 'Wed 9 Dec · 18:00', 'CET Electronics Lab', 'FREE'),
                    row('Tinkerhub CET', 'Oasis Hackathon 6.0', 'Fri 11 Dec · 10:00', 'Tinkerspace Kochi', '₹499'),
                    row('GDG Cloud Trivandrum', 'Build with AI — 24h Hackathon', 'Sat 12 Dec · 09:00',
                        'Technopark Phase 3', 'FREE'),
                    row('IEDC CET', 'Ideathon: Campus Problems', 'Thu 17 Dec · 10:00', 'CET Seminar Hall', 'FREE'),
                    row('Kochi Devs Collective', 'Web3 Weekend Hack', 'Sat 19 Dec · 09:00', 'Infopark, Kochi', '₹299'),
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
  goldenBoth('screen-X3-search-results', const Size(393, 1114), searchResults, fill: true);
}
