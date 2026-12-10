// One certificate (Figma T9 548:25754, dark 548:25879), 393x1025, with
// Figma's copy. The render is the club's design (masked); status bar and
// gesture bar are system (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_feedback.dart';
import 'package:finnet/features/profile/presentation/redesign/certificate_detail_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget certificateDetail() => MediaQuery(
      data: const MediaQueryData(
          size: Size(393, 1025), padding: EdgeInsets.only(bottom: 34), viewPadding: EdgeInsets.only(bottom: 34)),
      child: SizedBox(
        width: 393,
        height: 1025,
        child: Column(children: [
          const SizedBox(height: 54), // iOS status bar (system; masked)
          Expanded(
            child: CertificateDetailView(
              preview: const SizedBox(
                width: 300,
                height: 212,
                child: FittedBox(
                  fit: BoxFit.fill,
                  child: MoaCertificateArt(name: 'Nikhil Varma', event: 'Oasis Hackathon 5.0 — Winner'),
                ),
              ),
              title: 'OASIS HACKATHON 5.0 — WINNER',
              number: 'MOA-CRT-8K21-0912',
              onCopyNumber: () {},
              clubName: 'Tinkerhub CET',
              issued: '12 Sep 2026',
              type: 'Competition',
              pinned: true,
              onPin: () {},
              onVerify: () {},
              onDownload: () {},
              onLinkedIn: () {},
              onMore: () {},
            ),
          ),
        ]),
      ),
    );

void main() {
  goldenBoth('screen-T9-certificate', const Size(393, 1025), certificateDetail, fill: true);
}
