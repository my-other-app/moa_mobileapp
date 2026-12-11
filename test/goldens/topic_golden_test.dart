// Topic page (Figma X7 524:21129, dark 524:21379), 393x1607, with Figma's
// copy: AI & ML. The hero (topic art over its wash, under glass buttons),
// posters and club logos are data (masked); the status bar is system.
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/topics/presentation/redesign/topic_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget topicPage() => Builder(builder: (context) {
      final c = context.moa;
      MoaEventRow row(String club, String title, String date, String place, {MoaIcons icon = MoaIcons.mapPin}) =>
          MoaEventRow(
            thumb: ColoredBox(color: c.sunken),
            club: club,
            title: title,
            date: date,
            place: place,
            placeIcon: icon,
            price: 'FREE',
            saved: false,
            onSave: _noop,
          );
      return SizedBox(
        width: 393,
        height: 1607,
        child: Stack(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 54), // iOS status bar (system; masked)
            const TopicHero(tint: Color(0xFFD6F1FA), onBack: _noop, onShare: _noop),
            const SizedBox(height: 20),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: TopicTitleBlock(
                name: 'AI & ML',
                description: 'Agents, LLMs, computer vision and everything in between.',
                stats: [
                  (value: '18', label: 'upcoming'),
                  (value: '6', label: 'clubs'),
                  (value: '1.2k', label: 'following'),
                ],
                following: false,
                onFollow: _noop,
              ),
            ),
            const SizedBox(height: 24),
            const MoaSectionHead(title: 'Upcoming', onSeeAll: _noop, seeAllLabel: 'See all 18'),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: moaRowsWithDividers(context, [
                  row('GDG Cloud Trivandrum', 'Build with AI — 24h Hackathon', 'Sat 12 Dec · 09:00', 'Technopark Phase 3'),
                  row('IEEE CET', 'Intro to Computer Vision', 'Tue 15 Dec · 16:00', 'CET, Trivandrum'),
                  row('Tinkerhub CET', 'Prompt Engineering 101', 'Fri 18 Dec · 17:00', 'Online', icon: MoaIcons.video),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            const MoaSectionHead(title: 'Clubs in AI & ML', onSeeAll: _noop, seeAllLabel: 'See all 6'),
            const SizedBox(height: 12),
            const MoaRail(height: 196, gap: 12, children: [
              MoaPopularClubCard(
                name: 'Tinkerhub CET',
                onTap: _noop,
                place: 'CET, Trivandrum',
                topics: '🤖 AI · 💻 Development',
                stats: '184 followers · 3 upcoming',
              ),
              MoaPopularClubCard(
                name: 'IEDC CET',
                onTap: _noop,
                place: 'CET, Trivandrum',
                topics: '🚀 Startups · 🤖 AI',
                stats: '212 followers · 2 upcoming',
              ),
            ]),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TopicRelated(topics: [
                for (final n in ['Development', 'Deep Tech', 'Startups', 'Robotics', 'Data Science'])
                  (key: n, name: n, onTap: _noop),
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
  goldenBoth('screen-X7-topic', const Size(393, 1607), topicPage, fill: true);
}
