// Explore › Events (Figma X1 512:19052, dark 512:19370) at the frame's full
// size, 393x2202, with Figma's copy. Posters and topic art are data (drawn
// as placeholders, masked); the status bar is system (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/discover/presentation/redesign/explore_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

ExploreDay _day(String w, String d, {bool today = false, bool busy = false}) =>
    (weekday: w, day: d, today: today, busy: busy, onTap: _noop, label: '$w $d');

Widget explore() => Builder(builder: (context) {
      final c = context.moa;
      Widget thumb() => ColoredBox(color: c.sunken);
      MoaEventRow row(String club, String title, String date, String place, String price,
              {MoaIcons icon = MoaIcons.mapPin}) =>
          MoaEventRow(
            thumb: thumb(),
            club: club,
            title: title,
            date: date,
            place: place,
            placeIcon: icon,
            price: price,
            saved: false,
            onSave: _noop,
          );
      MoaTopicTile tile(String title, String sub) =>
          MoaTopicTile(title: title, subtitle: sub, onTap: _noop, width: double.infinity, height: 232);
      return SizedBox(
        width: 393,
        height: 2202,
        child: Stack(children: [
          Column(children: [
            const SizedBox(height: 54), // iOS status bar (system; masked)
            Expanded(
              child: ExploreView(
                physics: const NeverScrollableScrollPhysics(),
                header: ExploreHeader(onCalendar: _noop, onSearch: _noop, onFilters: _noop, tab: 0, onTab: (_) {}),
                days: [
                  _day('SUN', '6', today: true),
                  _day('MON', '7'),
                  _day('TUE', '8', busy: true),
                  _day('WED', '9'),
                  _day('THU', '10', busy: true),
                  _day('FRI', '11', busy: true),
                  _day('SAT', '12', busy: true),
                ],
                onCalendar: _noop,
                chips: const [
                  MoaChip(label: 'All', selected: true, onTap: _noop),
                  MoaChip(label: 'Hackathons', onTap: _noop),
                  MoaChip(label: 'Workshops', onTap: _noop),
                  MoaChip(label: 'Talks', onTap: _noop),
                  MoaChip(label: 'Meetups', onTap: _noop),
                ],
                listTitle: 'Happening this week',
                listSubtitle: '12 events near CET · Trivandrum',
                events: [
                  row('IEEE CET', 'Intro to Embedded Rust', 'Tue 8 Dec · 16:00', 'CET, Trivandrum', 'FREE'),
                  row('IEDC CET', 'Pitch Night: Student Demo Day', 'Thu 10 Dec · 18:00', 'CET Seminar Hall', 'FREE'),
                  row('Tinkerhub CET', 'Oasis Hackathon 6.0', 'Fri 11 Dec · 10:00', 'Tinkerspace Kochi', '₹499'),
                  row('GDG Cloud Trivandrum', 'Build with AI — 24h Hackathon', 'Sat 12 Dec · 09:00',
                      'Technopark Phase 3', 'FREE'),
                  row('IEDC CET', 'Blender 3D: 2-day workshop', 'Sat 12 Dec · 18:00', 'Online', '₹199',
                      icon: MoaIcons.video),
                ],
                seeAllLabel: 'See all 12 events',
                onSeeAll: _noop,
                topics: [
                  tile('Development', '24 upcoming events'),
                  tile('AI & ML', '18 upcoming events'),
                  tile('Startups', '15 upcoming events'),
                  tile('Deep Tech', '11 upcoming events'),
                  tile('Design', '9 upcoming events'),
                  tile('Cultural', '7 upcoming events'),
                ],
                onSeeAllTopics: _noop,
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
  goldenBoth('screen-X1-explore', const Size(393, 2202), explore, fill: true);
}
