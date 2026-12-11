// Edit interests (Figma P3 563:29945, dark 563:30106), 393x865, with
// Figma's copy. Masked: the status bar, the gesture bar and the chips' emoji
// (system-drawn; approved, drawn in a fixed 14 px box).
@Tags(['golden'])
library;

import 'package:finnet/features/profile/presentation/redesign/edit_interests_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

InterestChoice _c(String emoji, String label, [bool selected = false]) =>
    (emoji: emoji, label: label, selected: selected, onTap: _noop, key: null);

Widget editInterests() => SizedBox(
      width: 393,
      height: 865,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 54), // iOS status bar (system; masked)
        Expanded(
          child: MediaQuery(
            data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34), viewPadding: EdgeInsets.only(bottom: 34)),
            child: EditInterestsView(
              count: 5,
              onSave: _noop,
              groups: [
                (title: 'Tech', choices: [
                  _c('💻', 'Coding', true),
                  _c('🤖', 'AI/ML', true),
                  _c('📱', 'App dev'),
                  _c('🌐', 'Web'),
                  _c('🔐', 'Security'),
                  _c('☁️', 'Cloud'),
                  _c('🏆', 'Competitive coding', true),
                ]),
                (title: 'Make & design', choices: [
                  _c('🎨', 'UI/UX', true),
                  _c('🎬', 'Video'),
                  _c('📷', 'Photography'),
                  _c('🧊', '3D'),
                ]),
                (title: 'Career', choices: [
                  _c('🚀', 'Startups', true),
                  _c('💼', 'Internships'),
                  _c('📈', 'Finance'),
                  _c('🎤', 'Public speaking'),
                ]),
                (title: 'Culture', choices: [
                  _c('🎵', 'Music'),
                  _c('💃', 'Dance'),
                  _c('🎭', 'Theatre'),
                  _c('⚽', 'Sports'),
                ]),
              ],
            ),
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-P3-edit-interests', const Size(393, 865), editInterests, fill: true);
}
