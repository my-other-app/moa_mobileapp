// You're in (Figma E8 537:22891, dark 537:22991) and Request sent (E9
// 537:23031, dark 537:23115), 393x852, with Figma's copy. E8's event thumb
// is data (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:finnet/features/events/presentation/redesign/registration_result_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget _frame(Widget child) => SizedBox(
      width: 393,
      height: 852,
      child: Column(children: [
        const SizedBox(height: 54), // iOS status bar (system; masked)
        Expanded(child: child),
      ]),
    );

Widget youreIn() => Builder(
      builder: (context) => _frame(RegistrationDoneView(
        email: 'nikhil.v@example.com',
        thumb: ColoredBox(color: context.moa.sunken),
        eventName: 'Oasis Hackathon 6.0',
        eventMeta: 'Fri 11 Dec · Tinkerspace Kochi',
        rows: const [
          ('Ticket', 'Student pass'),
          ('Name', 'Nikhil Varma'),
          ('Check-in', 'Fri 11 Dec · 8:30 AM'),
          ('Paid', '₹499 · UPI'),
        ],
        onViewTicket: _noop,
        onAddToCalendar: _noop,
        onClose: _noop,
        bottomInset: 34,
      )),
    );

Widget requestSent() => _frame(RequestSentView(
      lede: 'IEDC CET approves every seat for Founders’ Roundtable. You’ll hear back within 48 hours.',
      steps: const [
        RequestStep(MoaStepState.done, 'Request sent', 'Today, 6:42 PM'),
        RequestStep(MoaStepState.current, 'Club reviews your profile', 'Usually within 48 hours'),
        RequestStep(MoaStepState.todo, 'You get a ticket or a reply', 'We’ll notify you'),
      ],
      onBrowse: _noop,
      onWithdraw: _noop,
      onClose: _noop,
      bottomInset: 34,
    ));

void main() {
  goldenBoth('screen-E8-youre-in', const Size(393, 852), youreIn);
  goldenBoth('screen-E9-request-sent', const Size(393, 852), requestSent);
}
