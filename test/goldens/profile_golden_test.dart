// Profile (Figma P1 563:29510, dark 563:29680), 393x1075, with Figma's copy.
// Masked: the status bar (system), the avatar art (data), the tile emoji and
// the interest emoji (system-drawn; drawn in a fixed 13 px box).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/profile/presentation/redesign/profile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget profile() => SizedBox(
      width: 393,
      height: 1075,
      child: Stack(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 54), // iOS status bar (system; masked)
          Expanded(
            child: ProfileView(
              head: const ProfileHead(
                picture: ColoredBox(color: Color(0xFFF4A6A0)),
                name: 'Nikhil Varma',
                line: 'College of Engineering Trivandrum · 3rd year',
              ),
              tags: const [
                (emoji: '💻', label: 'Coding'),
                (emoji: '🚀', label: 'Startups'),
                (emoji: '🎨', label: 'UI/UX'),
                (emoji: '🤖', label: 'AI/ML'),
                (emoji: '🏆', label: 'Competitive coding'),
              ],
              events: '12',
              certificates: '4',
              badges: '6',
              onPublic: _noop,
              rows: const [
                ProfileMenuRow(icon: MoaIcons.pencil, title: 'Edit profile', detail: 'Name, college, number, interests'),
                ProfileMenuRow(icon: MoaIcons.award, title: 'My certificates', detail: '4 certificates · 2 pinned'),
                ProfileMenuRow(icon: MoaIcons.badgeCheck, title: 'My badges', detail: '6 of 15 earned'),
                ProfileMenuRow(icon: MoaIcons.bell, title: 'Notifications', detail: 'What we send you and when'),
                ProfileMenuRow(
                    icon: MoaIcons.scanLine,
                    title: 'Door mode',
                    detail: 'You’re volunteering at Build with AI today',
                    door: true),
                ProfileMenuRow(icon: MoaIcons.settings, title: 'Settings', detail: 'Appearance, privacy, account'),
                ProfileMenuRow(icon: MoaIcons.message, title: 'Help & support'),
                ProfileMenuRow(icon: MoaIcons.logOut, title: 'Log out', chevron: false, divider: false),
              ],
            ),
          ),
        ]),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: MoaTabBar(
            current: MoaTab.profile,
            onSelect: (_) {},
            debugShowHomeIndicator: true,
            platform: TargetPlatform.iOS,
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-P1-profile', const Size(393, 1075), profile, fill: true);
}
