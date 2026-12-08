// Participant guidelines as the agree step (Figma E11 540:22936, dark
// 540:23042), 393x917, with Figma's copy (parsed from organiser text).
@Tags(['golden'])
library;

import 'package:finnet/features/events/presentation/redesign/guidelines_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

const figmaGuidelines = '''- Be kind: No harassment of any kind. Organisers can remove anyone, no refund.
- Bring your college ID: Student passes are checked at the door.
- Build it here: All project code must be written during the 24 hours. Libraries and APIs are fine.
- Respect the venue: Food stays in the hall. Quiet room is for naps only.
- Photos: We take photos for the recap. Tell the desk if you’d rather not appear.''';

Widget guidelines() => SizedBox(
      width: 393,
      height: 917,
      child: Column(children: [
        const SizedBox(height: 54), // iOS status bar (system; masked)
        Expanded(
          child: GuidelinesView(
            title: 'Before you register',
            lede: 'GDG Cloud Trivandrum asks everyone at Build with AI to agree to these.',
            rules: parseGuidelines(figmaGuidelines),
            agree: true,
            agreed: true,
            onAgreedChanged: (_) {},
            onContinue: () {},
            bottomInset: 34,
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-E11-guidelines', const Size(393, 917), guidelines);
}
