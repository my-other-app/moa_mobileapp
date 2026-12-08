// Home › Following (Figma H2 466:18970 / dark 466:19130, 393x1386) and
// Following with no clubs (H3 466:19164 / dark 466:19281, 393x956), with
// Figma's copy. Club logos and posters are data: placeholders, masked.
@Tags(['golden'])
library;

import 'dart:convert';

import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_following.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/home/presentation/redesign/home_following_view.dart';
import 'package:finnet/features/home/presentation/redesign/home_for_you_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

/// A logo that is there (a 1x1 clear PNG; masked): the bubble draws its ring.
final ImageProvider _logo = MemoryImage(base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGBgAAAABQABpfZFQAAAAABJRU5ErkJggg=='));

Widget _screen(double height, Widget body) => SizedBox(
      width: 393,
      height: height,
      child: Stack(children: [
        Column(children: [
          const SizedBox(height: 54),
          HomeHeaderBar(
            tabs: const ['Discover', 'For you', 'Following'],
            selected: 2,
            onSelect: (_) {},
            onSearch: _noop,
            onBell: _noop,
            unread: true,
          ),
          Expanded(child: body),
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

Widget homeFollowing() => _screen(
      1386,
      HomeFollowingFeed(
        physics: const NeverScrollableScrollPhysics(),
        clubs: [
          MoaClubBubble(name: 'Tinkerhub', logo: _logo, ring: true, onTap: _noop),
          MoaClubBubble(name: 'IEDC CET', logo: _logo, ring: true, onTap: _noop),
          const MoaClubBubble(name: 'GDG Cloud', onTap: _noop),
          const MoaClubBubble(name: 'Kochi Devs', onTap: _noop),
          const MoaClubBubble(name: 'Campus Coders', onTap: _noop),
        ],
        items: const [
          MoaClubPostCard(
            title: 'Registrations are open',
            byline: 'Tinkerhub CET · 2 hours ago',
            body: 'Oasis Hackathon 6.0 — 120 spots, teams of up to 4. Requests are reviewed by '
                'Mon 11 Jan. Hack. Build. Repeat. 🚀',
            onOpen: _noop,
          ),
          MoaEventPost(
            closesIn: 'Registration closes in 07 h 32 min',
            title: 'Oasis Hackathon 6.0',
            club: 'Tinkerhub CET',
            meta: 'Hackathon  ✷  In person  ✷  ₹499  ✷  2 days',
            onOpen: _noop,
          ),
          MoaClubPostCard(
            title: 'Something is cooking 🔥',
            byline: 'IEDC CET · 1 hour ago',
            body: 'Hey fam! We’ve got something exciting lined up for you. Stay tuned for more '
                'deets dropping soon. ✨',
            onOpen: _noop,
          ),
        ],
      ),
    );

Widget homeFollowingEmpty() => _screen(
      956,
      const HomeFollowingEmpty(
        physics: NeverScrollableScrollPhysics(),
        onViewClubs: _noop,
        suggestionsLabel: 'Popular at CET',
        suggestions: [
          MoaFollowRow(
            name: 'Tinkerhub CET',
            subtitle: 'Makers, hackathons · 1,240 followers',
            onOpen: _noop,
            onFollow: _noop,
            divider: true,
          ),
          MoaFollowRow(
            name: 'IEDC CET',
            subtitle: 'Startups, pitching · 860 followers',
            onOpen: _noop,
            onFollow: _noop,
          ),
        ],
      ),
    );

void main() {
  goldenBoth('screen-H2-home-following', const Size(393, 1386), homeFollowing, fill: true);
  goldenBoth('screen-H3-home-following-empty', const Size(393, 956), homeFollowingEmpty, fill: true);
}
