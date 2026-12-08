// Event page, paid online on an iPhone (Figma E2 531:22060, dark 531:22240)
// at the frame's full size, 393x1981, with Figma's copy. Poster art and the
// club logo are data (masked); emoji are system-drawn (masked, Q6).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/events/presentation/redesign/event_detail_view.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

// A 1x1 PNG standing in for the club's logo art (masked).
final _logo = MemoryImage(base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='));

Widget eventPaidOnline() => Builder(
      builder: (context) => SizedBox(
        width: 393,
        height: 1981,
        child: Stack(children: [
          Column(children: [
            const SizedBox(height: 54), // iOS status bar (system; masked)
            const MoaAppBar(
              title: 'Workshop',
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
                tags: const ['Online', '2 evenings', 'Certificate'],
                title: 'BLENDER 3D: 2-DAY WORKSHOP',
                clubName: 'IEDC CET',
                clubMeta: 'Verified club · 212 followers',
                clubLogo: _logo,
                followLabel: 'Follow',
                onFollow: _noop,
                facts: const [
                  EventFact('🗓️', 'Dates', 'SAT 12 – SUN 13'),
                  EventFact('🕑', 'Time', '6:00 – 8:30 PM'),
                  EventFact('💰', 'Fee', '₹199'),
                  EventFact('⏳', 'Duration', '2 × 2.5 HRS'),
                  EventFact('💻', 'Where', 'ONLINE · MEET'),
                  EventFact('🎓', 'You get', 'CERTIFICATE'),
                ],
                about: 'Model, light and render your first 3D scene — the classic donut, then your own idea. '
                    'Live sessions with an instructor, recordings for 30 days.',
                highlights: const [
                  ('🍩', 'From blank scene to finished render'),
                  ('🖥️', 'Works on any laptop with Blender 4'),
                  ('📼', 'Recordings for 30 days'),
                ],
                onReadMore: _noop,
                speakers: const [
                  EventSpeakerLine(name: 'Arjun Nair', role: '3D artist'),
                ],
                onAllSpeakers: _noop,
                speakerCardsGrow: false,
                venueTitle: 'How to join',
                venueName: 'Online · Google Meet',
                venueDetail: 'Link appears in your ticket after payment',
                venueOnline: true,
                onGuidelines: _noop,
                onMessage: _noop,
              ),
            ),
          ]),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MoaEventActionBar(
              above: [
                Text('Payments for online events open on myotherapp.in — you’ll come straight back to your ticket.',
                    style: MoaType.postByline.copyWith(color: context.moa.muted)),
              ],
              price: '₹199',
              priceNote: 'Incl. taxes',
              label: 'Pay on web',
              icon: MoaIcons.externalLink,
              onPressed: _noop,
              bottomInset: 34,
            ),
          ),
        ]),
      ),
    );

void main() {
  goldenBoth('screen-E2-event-paid-online', const Size(393, 1981), eventPaidOnline, fill: true);
}
