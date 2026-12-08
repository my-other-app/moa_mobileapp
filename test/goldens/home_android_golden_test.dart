// Home › For you on Android (Figma H1A 468:20187, dark 468:20336) at the
// frame's full size, 412x1228, with Figma's copy: the H1 feed on 412 with the
// Android status bar (40) and tab bar. Pictures (club logos, posters) are data:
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

Widget homeForYouAndroid() => Builder(builder: (context) {
      return SizedBox(
        width: 412,
        height: 1228,
        child: Stack(children: [
          Column(children: [
            const SizedBox(height: 40), // Android status bar (system; masked)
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
              platform: TargetPlatform.android,
            ),
          ),
        ]),
      );
    });

void main() {
  goldenBoth('screen-H1A-home-for-you-android', const Size(412, 1228), homeForYouAndroid, fill: true);
}
