// Public profile & privacy (Figma P4 563:30150, dark 563:30285), 393x875,
// with Figma's copy. Masked: status bar, gesture bar, avatar art (data), the
// four badge emoji (system-drawn).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/profile/presentation/redesign/public_privacy_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _set(bool _) {}

PrivacySwitch _s(MoaIcons icon, String title, bool value, [String? detail]) =>
    (icon: icon, title: title, detail: detail, value: value, onChanged: _set, key: null);

Widget publicPrivacy() => SizedBox(
      width: 393,
      height: 875,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 54), // iOS status bar (system; masked)
        Expanded(
          child: PublicPrivacyView(
            picture: const ColoredBox(color: Color(0xFFF4A6A0)),
            name: 'Nikhil Varma',
            college: 'College of Engineering Trivandrum',
            badges: const ['🏆', '🚀', '🎤', '🧠'],
            switches: [
              _s(MoaIcons.graduationCap, 'College', true),
              _s(MoaIcons.badgeCheck, 'Badges', true),
              _s(MoaIcons.ticket, 'Events I attended', false),
              _s(MoaIcons.trophy, 'Show me on leaderboards', true, 'Quiz and quest rankings'),
              _s(MoaIcons.qrCode, 'Let people add me by QR', true, 'From My QR in Community'),
            ],
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-P4-public-profile', const Size(393, 875), publicPrivacy, fill: true);
}
