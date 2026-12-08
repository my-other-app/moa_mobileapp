// Choose a ticket sheet (Figma E3 535:22035, dark 535:22133), 393x852, with
// Figma's copy. The event page behind the scrim is masked (another screen).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/events/presentation/redesign/choose_ticket_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget chooseTicket() => SizedBox(
      width: 393,
      height: 852,
      child: Stack(children: [
        const Positioned.fill(child: ColoredBox(color: moaSheetScrim)),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 560,
          child: ChooseTicketSheetView(
            expand: true,
            subtitle: 'Oasis Hackathon 6.0 · Fri 11 Dec',
            choices: const [
              TicketChoice(id: 1, title: 'Student pass', body: 'College ID checked at the door · meals included', price: '₹499'),
              TicketChoice(id: 2, title: 'Professional', body: 'For working developers and designers', price: '₹999'),
              TicketChoice(id: 3, title: 'Team of 4', body: 'One registration for the whole team · save ₹197', price: '₹1,799'),
            ],
            selected: 1,
            onSelect: (_) {},
            onContinue: () {},
            note: 'Free cancellation until 48 hours before the event.',
            bottomInset: 34,
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-E3-choose-ticket', const Size(393, 852), chooseTicket);
}
