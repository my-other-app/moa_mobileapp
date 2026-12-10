// Calendar (Figma X6 522:21156, dark 522:21477), 393x1099, with Figma's
// copy: December 2026, today the 6th, the 12th picked. Posters are data
// (masked); the status bar is system.
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_calendar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

const _busy = {8, 10, 11, 12, 15, 18, 19, 20, 26, 29};

Widget calendar() => Builder(builder: (context) {
      final c = context.moa;
      MoaEventRow row(String club, String title, String date, String place, String price,
              {MoaIcons icon = MoaIcons.mapPin}) =>
          MoaEventRow(
            thumb: ColoredBox(color: c.sunken),
            club: club,
            title: title,
            date: date,
            place: place,
            placeIcon: icon,
            price: price,
            saved: false,
            onSave: _noop,
          );
      return SizedBox(
        width: 393,
        height: 1099,
        child: Stack(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 54), // iOS status bar (system; masked)
            const MoaAppBar(title: 'Calendar', onBack: _noop, action: MoaIcons.slidersHorizontal, onAction: _noop),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const CalendarMonthHead(label: 'December 2026', onPrevious: _noop, onNext: _noop),
                const SizedBox(height: 16),
                CalendarMonthGrid(
                  month: '2026-12',
                  busy: (d) => _busy.contains(int.parse(d.substring(8))),
                  today: '2026-12-06',
                  selected: '2026-12-12',
                  onDay: (_) {},
                ),
                const SizedBox(height: 16),
                const CalendarLegend(),
                const SizedBox(height: 16),
                const CalendarDayHead(day: '2026-12-12', count: '3 events'),
                const SizedBox(height: 16),
                ...moaRowsWithDividers(context, [
                  row('GDG Cloud Trivandrum', 'Build with AI — 24h Hackathon', 'Sat 12 Dec · 09:00',
                      'Technopark Phase 3', 'FREE'),
                  row('Dhwani CET', 'Unplugged: Open Mic Night', 'Sat 12 Dec · 17:30', 'CET Open Air Theatre', 'FREE'),
                  row('IEDC CET', 'Blender 3D: 2-day workshop', 'Sat 12 Dec · 18:00', 'Online', '₹199',
                      icon: MoaIcons.video),
                ]),
              ]),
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
  goldenBoth('screen-X6-calendar', const Size(393, 1099), calendar, fill: true);
}
