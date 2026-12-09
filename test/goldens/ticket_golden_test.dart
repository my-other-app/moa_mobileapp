// My ticket (Figma T3 546:23706, dark 546:24031), 393x852, with Figma's
// copy. Poster and QR are data (masked); status bar and home indicator are
// system (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_screen_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget ticket() => Builder(builder: (context) {
      final c = context.moa;
      return SizedBox(
        width: 393,
        height: 852,
        child: ColoredBox(
          color: c.linkText,
          child: Column(children: [
            const SizedBox(height: 54), // iOS status bar (system; masked)
            Expanded(
              child: TicketScreenView(
                onShare: () {},
                onMore: () {},
                primary: (label: 'Add to wallet', icon: MoaIcons.wallet, onTap: () {}, key: null),
                secondary: (label: 'Download', icon: MoaIcons.download, onTap: () {}, key: null),
                bottomInset: 34,
                card: MoaTicketCard(
                  poster: ColoredBox(color: c.sunken),
                  title: 'BUILD WITH AI — 24H HACKATHON',
                  facts: const [
                    ('Date', 'Sun 20 Dec'),
                    ('Time', '9:00 AM'),
                    ('Venue', 'Technopark Ph 3, Gate 2'),
                    ('Ticket ID', 'MOA-7F3K-2291'),
                    ('Holder', 'Nikhil Varma'),
                    ('Type', 'Free · Participant'),
                  ],
                  qr: const SizedBox(),
                ),
              ),
            ),
          ]),
        ),
      );
    });

void main() {
  goldenBoth('screen-T3-ticket', const Size(393, 852), ticket);
}
