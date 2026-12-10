// Give a ticket back: T6 sheet (Figma 548:25217, dark 548:25337) and T7
// result (548:25375, dark 548:25461), 393x852, with Figma's copy. T6's
// ticket screen behind the sheet is another screen (masked), and its
// "Cancel ticket" button is masked: the REST export draws the instance's
// stale raw paint (#808080, "Button") instead of its Danger variant.
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_cancel_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget cancelSheet() => Builder(
      builder: (context) => SizedBox(
        width: 393,
        height: 852,
        child: Stack(children: [
          Positioned.fill(child: ColoredBox(color: context.moa.linkText)),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 590,
            child: TicketCancelSheetView(
              expand: true,
              subtitle: 'Oasis Hackathon 6.0 · Sat 23 Jan',
              cancellable: true,
              refund: const (ticket: 'Student pass', price: '₹499', fee: '₹0 · free until 21 Jan', back: '₹499'),
              note: 'Refund goes to the UPI account you paid from, in 5–7 working days. Your team Null Pointers will be told.',
              reason: 'Can’t make it',
              onReason: (_) {},
              busy: false,
              onCancel: () {},
              onKeep: () {},
              bottomInset: 34,
            ),
          ),
        ]),
      ),
    );

Widget cancelled() => SizedBox(
      width: 393,
      height: 852,
      child: Column(children: [
        const SizedBox(height: 54), // iOS status bar (system; masked)
        Expanded(
          child: TicketCancelledView(
            eventName: 'Oasis Hackathon 6.0',
            refund: '₹499',
            cancelledAt: 'Today, 4:18 PM',
            refundLine: '₹499 to nikhil@okaxis · Ref RFD-55K2',
            reachesBy: 'By Thu 24 Dec',
            onTickets: () {},
            onHelp: () {},
            onClose: () {},
            bottomInset: 34,
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-T6-cancel-ticket', const Size(393, 852), cancelSheet);
  goldenBoth('screen-T7-ticket-cancelled', const Size(393, 852), cancelled);
}
