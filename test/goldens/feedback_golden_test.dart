// Event feedback (Figma E15 600:23347 / 600:23441, E16 600:23490 /
// 600:23591, E17 600:23643 / 600:23744, E18 600:23778 / 600:23836) with
// Figma's copy. Status bar and gesture handle are system (masked); the
// certificate art on E18 stands for the club's own design (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_feedback.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/events/presentation/redesign/feedback_survey_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget _frame(double h, Widget child) => SizedBox(
      width: 393,
      height: h,
      child: Column(children: [
        const SizedBox(height: 54), // iOS status bar (system; masked)
        Expanded(child: child),
      ]),
    );

Widget scale() => _frame(
      852,
      FeedbackStepView(
        intro: const MoaIntroCard(
          initials: 'GC',
          title: '4 quick questions about Build with AI',
          body: 'About 1 minute · finishing unlocks your certificate',
        ),
        progressLabel: 'Question 1 of 4',
        club: 'GDG Cloud Trivandrum',
        progress: 90 / 361,
        questions: [
          FeedbackScaleQuestion(
            label: 'How likely are you to recommend this event to a friend?',
            min: 0,
            max: 10,
            picked: 9,
            onPick: (_) {},
            lowLabel: '0 · Not likely',
            highLabel: '10 · Very likely',
          ),
        ],
        primaryLabel: 'Next',
        onPrimary: () {},
        bottomInset: 34,
      ),
    );

Widget choices() => _frame(
      876,
      FeedbackStepView(
        progressLabel: 'Questions 2–3 of 4',
        club: 'GDG Cloud Trivandrum',
        progress: 270 / 361,
        questions: [
          FeedbackChoiceQuestion(
            label: 'Which sessions did you go to?',
            multi: true,
            options: const [
              FeedbackOption('a', 'Keynote — on-device AI', note: 'Sat 09:30 · Main hall'),
              FeedbackOption('b', 'Agents workshop', note: 'Sat 10:30 · Room A'),
              FeedbackOption('c', 'Hack night', note: 'Sat 20:00 onwards'),
              FeedbackOption('d', 'Demo day & judging', note: 'Sun 14:00 · Main hall'),
            ],
            picked: const {'a', 'b', 'd'},
            onToggle: (_) {},
          ),
          FeedbackChoiceQuestion(
            label: 'Would you come back next year?',
            multi: false,
            options: const [
              FeedbackOption('yes', 'Yes, definitely'),
              FeedbackOption('maybe', 'Maybe'),
              FeedbackOption('no', 'Probably not'),
            ],
            picked: const {'yes'},
            onToggle: (_) {},
          ),
        ],
        primaryLabel: 'Next',
        onPrimary: () {},
        onBack: () {},
        bottomInset: 34,
      ),
    );

Widget text() => _frame(
      852,
      FeedbackStepView(
        progressLabel: 'Question 4 of 4',
        club: 'GDG Cloud Trivandrum',
        progress: 1,
        questions: [
          FeedbackTextQuestion(
            label: 'What should we change next time?',
            controller: TextEditingController(
                text: 'More power sockets near the hack tables, and a quieter room for the night shift.'),
            maxLength: 300,
            suggestions: const ['Wi-Fi', 'Food', 'Timing', 'Mentors'],
          ),
        ],
        after: MoaSwitchCard(
          icon: MoaIcons.eyeOff,
          title: 'Send without my name',
          body: 'The club sees your answers, not who wrote them',
          value: true,
          onChanged: (_) {},
        ),
        primaryLabel: 'Submit',
        primaryIcon: MoaIcons.send,
        onPrimary: () {},
        onBack: () {},
        bottomInset: 34,
      ),
    );

Widget thanks() => _frame(
      852,
      FeedbackThanksView(
        title: 'Thanks, Nikhil!',
        lede: 'Your answers went to GDG Cloud Trivandrum. They see ratings as totals, '
            'and your written answer arrives without your name.',
        certificateName: 'Nikhil Varma',
        certificateEvent: 'Event name',
        onCertificate: () {},
        onBackToEvent: () {},
      ),
    );

void main() {
  goldenBoth('screen-E15-feedback-scale', const Size(393, 852), scale);
  goldenBoth('screen-E16-feedback-choices', const Size(393, 876), choices);
  goldenBoth('screen-E17-feedback-text', const Size(393, 852), text);
  goldenBoth('screen-E18-feedback-thanks', const Size(393, 852), thanks);
}
