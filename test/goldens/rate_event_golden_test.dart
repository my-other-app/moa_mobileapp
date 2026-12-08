// Rate the event (Figma E13 540:23088, dark 540:23212), 393x852, with
// Figma's copy. The page behind the scrim is masked (another screen); the
// faces' emoji are system-drawn (masked, Q6).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/events/presentation/redesign/rate_event_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget rate() => SizedBox(
      width: 393,
      height: 852,
      child: Stack(children: [
        const Positioned.fill(child: ColoredBox(color: moaSheetScrim)),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 640,
          child: RateEventView(
            expand: true,
            subtitle: 'Build with AI · GDG Cloud Trivandrum',
            rating: 4,
            onRate: (_) {},
            standouts: const ['Mentors', 'Food', 'Venue', 'Wi-Fi', 'Organisation', 'Prizes', 'Networking'],
            picked: const {'Mentors', 'Organisation', 'Networking'},
            onPick: (_) {},
            review: TextEditingController(text: 'Mentor rounds every hour were super useful. Wi-Fi dropped around 2 AM.'),
            onSubmit: () {},
            note: 'The club sees your rating, not your name.',
            bottomInset: 34,
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-E13-rate-event', const Size(393, 852), rate);
}
