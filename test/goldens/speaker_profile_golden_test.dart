// Speaker profile (Figma E14 540:23256, dark 540:23423), 393x1104, with
// Figma's copy. Emoji and the event poster are masked.
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/speakers/presentation/redesign/speaker_profile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget speaker() => Builder(
      builder: (context) => SizedBox(
        width: 393,
        height: 1104,
        child: Column(children: [
          const SizedBox(height: 54),
          const MoaAppBar(
            title: 'Speaker',
            inline: true,
            actions: [MoaAppBarIcon(icon: MoaIcons.share, label: 'Share', onTap: _noop)],
          ),
          Expanded(
            child: SpeakerProfileView(
              physics: const NeverScrollableScrollPhysics(),
              name: 'Dr. Anjali Menon',
              initials: 'AM',
              subtitle: 'ML researcher · Bengaluru',
              following: false,
              onFollow: _noop,
              secondLabel: 'Message',
              onSecond: _noop,
              stats: const [('🎤', 'Talks', '14'), ('👥', 'Followers', '2.3k'), ('⭐', 'Rating', '4.9')],
              bio: 'Works on small vision models that run on cheap phones. Mentors student teams at hackathons '
                  'across Kerala and Karnataka.',
              topics: const ['Computer vision', 'On-device ML', 'Python'],
              upcoming: [
                SpeakerEventLine(
                  thumb: ColoredBox(color: context.moa.sunken),
                  club: 'GDG Cloud Trivandrum',
                  title: 'Build with AI — 24h hackathon',
                  date: 'Sat 12 Dec · 9:00 AM',
                  place: 'Technopark Ph 3',
                  price: 'Free',
                  saved: false,
                ),
              ],
              past: const [
                SpeakerTalkLine(title: 'Tiny models, big impact', subtitle: 'IEEE CET · Oct 2026'),
                SpeakerTalkLine(title: 'Shipping vision on a ₹8k phone', subtitle: 'Tinkerhub CET · Aug 2026'),
                SpeakerTalkLine(title: 'Intro to PyTorch', subtitle: 'IEDC CET · Jun 2026'),
              ],
            ),
          ),
        ]),
      ),
    );

void main() {
  goldenBoth('screen-E14-speaker', const Size(393, 1104), speaker, fill: true);
}
