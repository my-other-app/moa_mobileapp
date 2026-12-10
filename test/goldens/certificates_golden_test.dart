// Certificates (Figma T8 548:25495, dark 548:25698) and its empty state
// (T10 589:22845, dark 589:22940), 393x852, with Figma's copy. Thumbs are
// the clubs' designs (masked); status bar and gesture bar are system
// (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_empty.dart';
import 'package:finnet/core/design/widgets/moa_feedback.dart';
import 'package:finnet/features/profile/presentation/redesign/certificates_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget _phone(Widget body) => MediaQuery(
      data: const MediaQueryData(size: Size(393, 852), padding: EdgeInsets.only(bottom: 34)),
      child: SizedBox(
        width: 393,
        height: 852,
        child: Column(children: [
          const SizedBox(height: 54), // iOS status bar (system; masked)
          Expanded(child: body),
        ]),
      ),
    );

Widget _row(String title, String meta, String date) => MoaCertificateRow(
      thumb: FittedBox(fit: BoxFit.cover, child: MoaCertificateArt(name: 'Nikhil Varma', event: title)),
      title: title,
      meta: meta,
      date: date,
      onTap: () {},
    );

Widget certificates() => _phone(CertificatesView(
      physics: const NeverScrollableScrollPhysics(),
      tab: 1,
      onTab: (_) {},
      sortLabel: 'SORT · NEWEST',
      onSort: () {},
      content: [
        _row('Build with AI — 24h hackathon', 'GDG Cloud Trivandrum · Hackathon', '14 Nov 2026'),
        _row('Blender 3D workshop', 'IEDC CET · Workshop', '24 Oct 2026'),
        _row('Oasis Hackathon 5.0 — Winner', 'Tinkerhub CET · Competition', '12 Sep 2026'),
        _row('Pitch Night', 'IEDC CET · Talk', '2 Aug 2026'),
      ],
    ));

Widget certificatesEmpty() => _phone(CertificatesView(
      physics: const NeverScrollableScrollPhysics(),
      tab: 1,
      onTab: (_) {},
      showSearch: false,
      content: [
        MoaEmptyState(
          title: 'NO CERTIFICATES YET',
          body: 'Attend an event and your certificate lands here as soon as the organiser issues it.',
          actionLabel: 'EXPLORE EVENTS',
          onAction: () {},
        ),
      ],
    ));

void main() {
  goldenBoth('screen-T8-certificates', const Size(393, 852), certificates, fill: true);
  goldenBoth('screen-T10-certificates-empty', const Size(393, 852), certificatesEmpty, fill: true);
}
