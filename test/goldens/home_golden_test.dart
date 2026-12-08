// Home › For you (Figma H1 466:18718, dark 466:18947) at the frame's full
// size, 393x2510, with Figma's copy. Pictures (club logos, posters) are data:
// drawn as placeholders here and masked in the compare (masks: SCREENS.md).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_next_event_card.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/home/presentation/redesign/home_for_you_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

/// No picture: the sunken placeholder shows (pictures are masked).
const ImageProvider? _none = null;

Widget homeForYou() => Builder(builder: (context) {
      return SizedBox(
        width: 393,
        height: 2510,
        child: Stack(children: [
          Column(children: [
            const SizedBox(height: 54), // iOS status bar (system; masked)
            HomeHeaderBar(
              tabs: const ['Discover', 'For you', 'Following'],
              selected: 1,
              onSelect: (_) {},
              onSearch: _noop,
              onBell: _noop,
              unread: true,
            ),
            Expanded(
              child: HomeForYouFeed(
                physics: const NeverScrollableScrollPhysics(),
                pickedLabel: 'Picked for you · near CET',
                nextEvent: MoaNextEventCard(
                  poster: _none,
                  when: 'Sun 20 Dec · 09:00 · in 3 days',
                  title: 'Build with AI: Gemini Hackathon',
                  venue: 'Technopark Phase 3 · Gate 2',
                  meta: 'Your ticket works offline',
                  onViewTicket: _noop,
                  onDirections: _noop,
                ),
                items: const [
                  MoaEventPost(
                    closesIn: 'Registration closes in 07 h 32 min',
                    title: 'Oasis Hackathon 6.0',
                    club: 'Tinkerhub CET',
                    meta: 'Hackathon  ✷  In person  ✷  ₹499  ✷  2 days',
                    logo: _none,
                    poster: _none,
                    onOpen: _noop,
                  ),
                  MoaEventPost(
                    title: 'Rasta Naap 2026',
                    club: 'IEDC CET',
                    meta: 'Cultural  ✷  In person  ✷  Free  ✷  1 day',
                    onOpen: _noop,
                  ),
                  MoaClubPostCard(
                    title: 'Something is cooking 🔥',
                    byline: 'IEDC CET · 1 hour ago',
                    body: 'Hey fam! We’ve got something exciting lined up for you. '
                        'Don’t miss out — stay tuned for the big reveal this Friday.',
                    onOpen: _noop,
                  ),
                  MoaEventPost(
                    title: 'Flutter Forward Kochi',
                    club: 'Kochi Devs Collective',
                    meta: 'Meetup  ✷  In person  ✷  ₹299  ✷  1 day',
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
    });

void main() {
  goldenBoth('screen-H1-home-for-you', const Size(393, 2510), homeForYou, fill: true);
}
