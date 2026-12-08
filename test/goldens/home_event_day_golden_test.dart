// Home › event day (Figma H4 467:19443 / dark 467:19625, 393x1526): the For
// you feed with the live banner, the checked-in next event and the next
// sessions. Pictures masked.
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_event_day.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_next_event_card.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/home/presentation/redesign/home_for_you_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget homeEventDay() => SizedBox(
      width: 393,
      height: 1526,
      child: Stack(children: [
        Column(children: [
          const SizedBox(height: 54),
          HomeHeaderBar(
            tabs: const ['Discover', 'For you', 'Following'],
            selected: 1,
            onSelect: (_) {},
            onSearch: _noop,
            onBell: _noop,
            unread: true,
          ),
          const Expanded(
            child: HomeForYouFeed(
              physics: NeverScrollableScrollPhysics(),
              pickedLabel: 'Picked for you · near CET',
              liveBanner: MoaLiveBanner(
                kicker: 'Live now · Build with AI',
                text: 'Keynote in Main hall — polls and Q&A are open',
                onJoin: _noop,
              ),
              nextEvent: MoaNextEventCard(
                poster: null,
                when: 'Today · 09:00 – 18:00',
                title: 'Build with AI: Gemini Hackathon',
                venue: 'Technopark Phase 3 · Gate 2',
                meta: 'Checked in at 09:12 · Booth quest 3 of 5',
                onViewTicket: _noop,
                onDirections: _noop,
              ),
              agenda: MoaAgendaCard(slots: [
                MoaAgendaSlotData(time: '09:30', title: 'Keynote — what’s new in Gemini', room: 'Main hall', now: true),
                MoaAgendaSlotData(time: '10:30', title: 'Workshop — Gemma on Android', room: 'Room A'),
                MoaAgendaSlotData(time: '13:00', title: 'Hacking starts', room: 'Main hall'),
              ]),
              items: [
                MoaEventPost(
                  title: 'Rasta Naap 2026',
                  club: 'IEDC CET',
                  meta: 'Cultural  ✷  In person  ✷  Free  ✷  1 day',
                  onOpen: _noop,
                ),
              ],
            ),
          ),
        ]),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: MoaTabBar(
            current: MoaTab.home,
            onSelect: (_) {},
            debugShowHomeIndicator: true,
            platform: TargetPlatform.iOS,
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-H4-home-event-day', const Size(393, 1526), homeEventDay, fill: true);
}
