// Event page, sold out with its waiting list open (Figma E10 539:22606,
// dark 539:22843), 393x2540: E1's page with "How the waitlist works" under
// the club and the waitlist foot. Masks as E1's, moved down 187 px.
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'event_detail_golden_test.dart' show eventUpcoming;
import 'harness.dart';

void _noop() {}

void main() {
  goldenBoth(
    'screen-E10-event-waitlist',
    const Size(393, 2540),
    () => eventUpcoming(
      height: 2540,
      beforeFacts: const [
        MoaWaitlistCard(points: [
          'If someone cancels, spots go out in waitlist order.',
          'We notify you and hold the spot for 2 hours.',
          'Nothing to pay until you accept the spot.',
        ]),
      ],
      bar: const MoaEventActionBar(
        deadline: 'Sold out · 42 people on the waitlist',
        deadlineTrailing: 'You’d be #43',
        price: 'Free',
        priceNote: '0 spots left',
        label: 'Join waitlist',
        onPressed: _noop,
        bottomInset: 34,
      ),
    ),
    fill: true,
  );
}
