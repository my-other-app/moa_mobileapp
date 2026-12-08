// Event page, upcoming and free (Figma E1 531:21705, dark 531:21932) at the
// frame's full size, 393x2353, with Figma's copy. The poster art is data
// (masked); emoji are system-drawn (masked, Q6).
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

Widget eventUpcoming({double height = 2353, List<Widget> beforeFacts = const [], Widget? bar, bool android = false}) =>
    Builder(
      builder: (context) => SizedBox(
        width: android ? 412 : 393,
        height: height,
        child: Stack(children: [
          Column(children: [
            // iOS / Android status bar (system; masked)
            SizedBox(height: android ? 40 : 54),
            MoaAppBar(
              title: 'Hackathon',
              inline: true,
              android: android,
              actions: const [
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
                tags: const ['Beginners welcome', 'Teams of 1–4', 'Certificate'],
                title: 'Build with AI — 24h Hackathon',
                clubName: 'GDG Cloud Trivandrum',
                clubMeta: 'Verified club · 1.2k followers',
                followLabel: 'Follow',
                onFollow: _noop,
                beforeFacts: beforeFacts,
                facts: const [
                  EventFact('🗓️', 'Date', 'Sat 12 Dec'),
                  EventFact('🕑', 'Time', '09:00 AM'),
                  EventFact('💰', 'Registration fee', 'Free'),
                  EventFact('⏳', 'Duration', '24 hours'),
                  EventFact('📍', 'Location', 'Technopark Ph 3'),
                  EventFact('🏆', 'Prize pool', '₹50,000'),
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
                agenda: const [
                  EventAgendaLine(time: '09:00', title: 'Kick-off and team formation', place: 'Main hall'),
                  EventAgendaLine(time: '11:00', title: 'Workshop: building agents', place: 'Room A'),
                  EventAgendaLine(time: '13:00', title: 'Hacking starts', place: 'All floors'),
                  EventAgendaLine(time: '09:00', title: 'Demos and prizes (Sun)', place: 'Main hall'),
                ],
                onFullAgenda: _noop,
                speakers: const [
                  EventSpeakerLine(name: 'Dr. Anjali Menon', role: 'ML researcher'),
                  EventSpeakerLine(name: 'Rahul Varghese', role: 'Android engineer'),
                  EventSpeakerLine(name: 'Sneha Pillai', role: 'Product designer'),
                ],
                onAllSpeakers: _noop,
                speakerCardsGrow: false, // Q9b: the drawing's fixed 156
                venueName: 'Technopark Phase 3, Gate 2',
                venueDetail: 'Kazhakkoottam, Trivandrum · step-free access',
                onDirections: _noop,
                onGuidelines: _noop,
                onMessage: _noop,
              ),
            ),
          ]),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: bar ?? MoaEventActionBar(
              deadline: 'Registration closes in 2d 07h 32m',
              deadlineTrailing: '86 of 475 left',
              price: 'Free',
              priceNote: '475 spots',
              label: 'Register now',
              onPressed: _noop,
              // Android's drawing keeps the iOS foot's 46 px under the
              // button (34 + 12); a device gives its own inset (24 + 12).
              bottomInset: 34,
            ),
          ),
        ]),
      ),
    );

void main() {
  goldenBoth('screen-E1-event-upcoming', const Size(393, 2353), () => eventUpcoming(), fill: true);
  // E1A (Figma 570:20864, dark 570:21069): the same page on Android, 412x2323.
  goldenBoth('screen-E1A-event-android', const Size(412, 2323), () => eventUpcoming(height: 2323, android: true),
      fill: true);
}
