// My tickets, upcoming (Figma T1 546:23334, dark 546:23575), 393x1093, with
// Figma's copy. Posters are data (masked); status bar and home indicator
// are system (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/events/presentation/redesign/tickets_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget ticketsUpcoming() => Builder(builder: (context) {
      final c = context.moa;
      Widget thumb() => ColoredBox(color: c.sunken);
      Widget qr() => MoaIcon(MoaIcons.qrCode, size: 20, color: c.muted);
      return SizedBox(
        width: 393,
        height: 1093,
        child: Stack(children: [
          Column(children: [
            const SizedBox(height: 54), // iOS status bar (system; masked)
            Expanded(
              child: TicketsView(
                physics: const NeverScrollableScrollPhysics(),
                tab: 0,
                onTab: (_) {},
                content: [
                  MoaTicketNextCard(
                    poster: thumb(),
                    countdown: 'Starts in 3 days',
                    title: 'Build with AI — 24h hackathon',
                    meta: 'Sun 20 Dec · 9:00 AM · Technopark Ph 3',
                    onShowTicket: _noop,
                    onDirections: _noop,
                  ),
                  TicketsGroup(label: 'Later', rows: [
                    MoaEventRow(
                      thumb: thumb(),
                      club: 'IEDC CET',
                      title: 'Blender 3D workshop',
                      date: 'Sat 26 Dec · 10:00 AM',
                      place: 'Online · Google Meet',
                      placeIcon: MoaIcons.video,
                      price: '₹199 paid',
                      trailing: qr(),
                    ),
                    MoaEventRow(
                      thumb: thumb(),
                      club: 'GDG Cloud Kochi',
                      title: 'Flutter Forward Kochi',
                      date: 'Sat 9 Jan · 9:30 AM',
                      place: 'Kochi Marriott',
                      price: '₹199 paid',
                      trailing: qr(),
                    ),
                    MoaEventRow(
                      thumb: thumb(),
                      club: 'Tinkerhub CET',
                      title: 'Oasis Hackathon 6.0',
                      date: 'Sat 23 Jan · 10:00 AM',
                      place: 'Tinkerspace Kochi',
                      price: 'Student pass',
                      trailing: qr(),
                    ),
                  ]),
                ],
              ),
            ),
          ]),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MoaTabBar(
              current: MoaTab.tickets,
              onSelect: (_) {},
              debugShowHomeIndicator: true,
              platform: TargetPlatform.iOS,
            ),
          ),
        ]),
      );
    });

void main() {
  goldenBoth('screen-T1-tickets-upcoming', const Size(393, 1093), ticketsUpcoming, fill: true);
}
