// My tickets, past (Figma T5 548:24982, dark 548:25196), 393x966, with
// Figma's copy, built from list rows through the app's own T5 entries.
// Posters and the certificate thumb are data (masked); status bar and
// home indicator are system (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_rows.dart';
import 'package:finnet/features/events/presentation/redesign/tickets_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Map<String, dynamic> _row(int id, String club, String name, String at, String? place,
        {bool attended = true, bool certificate = false, Object? rating = const _None(), bool online = false}) =>
    {
      'id': id,
      'name': name,
      'club': {'id': id, 'name': club},
      'event_datetime': at,
      'location_name': place,
      'is_online': online,
      'is_attended': attended,
      if (certificate) 'has_certificate': true,
      if (certificate) 'certificate_url': 'https://myotherapp.in/certificates/q7Lk2Vb9_xR4mT0aZ-c8N$id',
      if (rating is! _None) 'user_rating': rating,
    };

class _None {
  const _None();
}

final _rows = [
  _row(1, 'GDG Cloud Trivandrum', 'Build with AI — 24h hackathon', '2026-11-14T09:00:00', 'Technopark Ph 3',
      certificate: true, rating: null),
  _row(2, 'IEDC CET', 'Pitch Night', '2026-11-06T18:00:00', 'CET Seminar Hall', rating: 4),
  _row(3, 'IEDC CET', 'Blender 3D workshop', '2026-10-24T10:00:00', null, online: true, certificate: true, rating: 5),
  _row(4, 'IEEE CET', 'Robotics Expo', '2026-10-11T10:00:00', 'CET Main Block', attended: false, rating: null),
];

Widget ticketsPast() {
  final entries = pastTicketEntries(_rows, now: DateTime(2026, 12, 11));
  // Figma's subtitle names the events short.
  final card = entries.first.$2 as MoaCertificatesReadyCard;
  entries[0] = (
    0,
    MoaCertificatesReadyCard(thumb: card.thumb, title: card.title, subtitle: 'From Build with AI and Blender 3D'),
  );
  return SizedBox(
    width: 393,
    height: 966,
    child: Stack(children: [
      Column(children: [
        const SizedBox(height: 54), // iOS status bar (system; masked)
        Expanded(
          child: TicketsView(
            physics: const NeverScrollableScrollPhysics(),
            tab: 1,
            onTab: (_) {},
            content: [
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                for (final (gap, w) in entries) Padding(padding: EdgeInsets.only(top: gap), child: w),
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
}

void main() {
  goldenBoth('screen-T5-tickets-past', const Size(393, 966), ticketsPast, fill: true);
}
