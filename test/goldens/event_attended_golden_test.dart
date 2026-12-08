// Past event, you attended (Figma E12 539:23080, dark 539:23349), 393x1813,
// with Figma's copy: "You were there!" + certificate, the recap, About,
// speakers; the ended foot asks for a rating. Poster and emoji masked.
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/events/presentation/redesign/event_detail_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget attended() => Builder(
      builder: (context) => SizedBox(
        width: 393,
        height: 1813,
        child: Stack(children: [
          Column(children: [
            const SizedBox(height: 54),
            const MoaAppBar(
              title: 'Hackathon',
              inline: true,
              actions: [
                MoaAppBarIcon(icon: MoaIcons.share, label: 'Share', onTap: _noop),
                MoaAppBarIcon(icon: MoaIcons.bookmark, label: 'Save', onTap: _noop),
              ],
            ),
            Expanded(
              child: EventDetailBody(
                physics: const NeverScrollableScrollPhysics(),
                poster: Container(
                  height: 361,
                  decoration: BoxDecoration(color: context.moa.sunken, borderRadius: BorderRadius.circular(8)),
                ),
                tags: const ['Ended · Sat 14 Nov', 'Beginners welcome', 'Teams of 1–4', 'Certificate'],
                title: 'Build with AI — 24h Hackathon',
                clubName: 'GDG Cloud Trivandrum',
                clubMeta: 'Verified club · 1.2k followers',
                followLabel: 'Follow',
                onFollow: _noop,
                beforeFacts: const [
                  MoaAttendedCard(
                    subtitle: 'Checked in 9:02 AM · Team Null Pointers',
                    certificateTitle: 'Certificate of participation',
                    certificateNote: 'PDF · verified by GDG Cloud Trivandrum',
                    onCertificate: _noop,
                  ),
                  MoaRecapSection(
                    stats: [('🧑‍💻', 'Showed up', '412'), ('🏆', 'Projects', '38'), ('⭐', 'Rating', '4.7')],
                    winner: 'Winner: “FarmSense” — crop-disease detection from a phone photo',
                  ),
                ],
                about: 'A day and a night of building with AI. Bring an idea or join one at the table — '
                    'mentors walk the floor every hour and demos start at 09:00 Sunday.',
                highlights: const [
                  ('💡', 'Solve real problems from Kerala startups'),
                  ('🧑‍🏫', 'Mentors from product teams every hour'),
                  ('🍕', 'Meals, snacks and a quiet nap room'),
                  ('🎓', 'Certificate for every finisher'),
                ],
                onReadMore: _noop,
                speakers: const [
                  EventSpeakerLine(name: 'Dr. Anjali Menon', role: 'ML researcher'),
                  EventSpeakerLine(name: 'Rahul Varghese', role: 'Android engineer'),
                  EventSpeakerLine(name: 'Sneha Pillai', role: 'Product designer'),
                ],
                onAllSpeakers: _noop,
                speakerCardsGrow: false,
              ),
            ),
          ]),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MoaEventActionBar(
              deadline: 'This event has ended',
              deadlineTrailing: 'Thanks for coming',
              deadlineMuted: true,
              price: 'How was it?',
              priceNote: 'Takes 30 seconds',
              label: 'Rate this event',
              onPressed: _noop,
              bottomInset: 34,
            ),
          ),
        ]),
      ),
    );

void main() {
  goldenBoth('screen-E12-event-attended', const Size(393, 1813), attended, fill: true);
}
