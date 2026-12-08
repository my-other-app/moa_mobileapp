// Home › Discover (Figma H0 478:18518, dark 478:18772) at the frame's full
// size, 393x2265, with Figma's copy. Pictures (club logos, posters, topic
// art) are data: drawn as placeholders here and masked in the compare.
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/home/presentation/redesign/home_discover_view.dart';
import 'package:finnet/features/home/presentation/redesign/home_for_you_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget homeDiscover() => SizedBox(
      width: 393,
      height: 2265,
      child: Stack(children: [
        Column(children: [
          const SizedBox(height: 54), // iOS status bar (system; masked)
          HomeHeaderBar(
            tabs: const ['Discover', 'For you', 'Following'],
            selected: 0,
            onSelect: (_) {},
            onSearch: _noop,
            onBell: _noop,
            unread: true,
          ),
          Expanded(
            child: HomeDiscoverFeed(
              physics: const NeverScrollableScrollPhysics(),
              place: 'Near CET · Trivandrum',
              onPlace: _noop,
              counts: '18 events · 6 clubs near you this month',
              quickFilters: const [
                MoaQuickFilterChip(label: 'Today', icon: MoaIcons.calendar, tone: MoaTopicTone.red, onTap: _noop),
                MoaQuickFilterChip(label: 'This weekend', icon: MoaIcons.sofa, tone: MoaTopicTone.purple, onTap: _noop),
                MoaQuickFilterChip(label: 'Free', icon: MoaIcons.ticket, tone: MoaTopicTone.teal, onTap: _noop),
                MoaQuickFilterChip(label: 'Online', icon: MoaIcons.video, tone: MoaTopicTone.blue, onTap: _noop),
              ],
              events: const [
                MoaEventPost(
                  closesIn: 'Registration closes in 07 h 32 min',
                  title: 'Oasis Hackathon 6.0',
                  club: 'Tinkerhub CET',
                  meta: 'Hackathon  ✷  In person  ✷  ₹499  ✷  2 days',
                  onOpen: _noop,
                ),
                MoaEventPost(
                  title: 'Rasta Naap 2026',
                  club: 'IEDC CET',
                  meta: 'Cultural  ✷  In person  ✷  Free  ✷  1 day',
                  onOpen: _noop,
                ),
              ],
              seeAllEventsLabel: 'See all 18 events',
              onSeeAllEvents: _noop,
              topics: const [
                MoaTopicTile(title: 'Development', subtitle: '24 upcoming events', onTap: _noop),
                MoaTopicTile(title: 'Deep Tech', subtitle: '11 upcoming events', onTap: _noop),
                MoaTopicTile(title: 'Design', subtitle: '9 upcoming events', onTap: _noop),
                MoaTopicTile(title: 'Startups', subtitle: '15 upcoming events', onTap: _noop),
              ],
              onSeeAllTopics: _noop,
              clubs: const [
                MoaPopularClubCard(
                  name: 'IEDC CET',
                  place: 'CET, Trivandrum',
                  topics: '🚀 Startups · 💡 Innovation',
                  stats: '212 followers · 2 upcoming',
                  onTap: _noop,
                ),
                MoaPopularClubCard(
                  name: 'Tinkerhub CET',
                  place: 'CET, Trivandrum',
                  topics: '🧑‍💻 Development · 🤖 AI',
                  stats: '184 followers · 1 upcoming',
                  onTap: _noop,
                ),
              ],
              onSeeAllClubs: _noop,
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
  goldenBoth('screen-H0-home-discover', const Size(393, 2265), homeDiscover, fill: true);
}
