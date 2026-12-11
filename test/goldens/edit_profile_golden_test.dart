// Edit profile (Figma P2 563:29756, dark 563:29919), 393x852, with Figma's
// copy. Masked: the status bar, the avatar art (data), the gesture bar.
// The Year of study field (not in Figma) sits below the drawing's last row,
// under the sticky foot: its top strip is masked (approved, needed control).
@Tags(['golden'])
library;

import 'package:finnet/features/profile/presentation/redesign/edit_profile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget editProfile() => SizedBox(
      width: 393,
      height: 852,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 54), // iOS status bar (system; masked)
        Expanded(
          child: MediaQuery(
            data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34), viewPadding: EdgeInsets.only(bottom: 34)),
            child: EditProfileView(
              picture: const ColoredBox(color: Color(0xFFF4A6A0)),
              onChangePicture: () {},
              onClearCollege: () {},
              name: TextEditingController(text: 'Nikhil Varma'),
              college: TextEditingController(text: 'College of Engineering Trivandrum'),
              whatsapp: TextEditingController(text: '9876543210'),
              whatsappMasked: '+91 98••• ••210',
              email: 'nikhil.v@example.com',
              emailHelper: 'Signed in with Google · can’t be changed here',
              interestsLine: 'Coding, Startups, UI/UX +2',
              onInterests: () {},
              year: '3rd year',
              onYear: () {},
              onSave: () {},
            ),
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-P2-edit-profile', iosPhone, editProfile, fill: true);
}
