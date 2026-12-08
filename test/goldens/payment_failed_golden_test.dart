// Payment didn't go through (Figma E7 537:22774, dark 537:22858), 393x852,
// with Figma's copy. The poster thumb is data (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/payments/presentation/redesign/payment_failed_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget failed() => Builder(
      builder: (context) => SizedBox(
        width: 393,
        height: 852,
        child: Column(children: [
          const SizedBox(height: 54), // iOS status bar (system; masked)
          Expanded(
            child: PaymentFailedView(
              lede: 'Your bank declined the request. No money was taken — your spot is held for 10 more minutes.',
              amount: '₹499',
              thumb: ColoredBox(color: context.moa.sunken),
              eventName: 'Oasis Hackathon 6.0',
              eventMeta: 'Fri 11 Dec · Tinkerspace Kochi',
              triedWith: 'Any UPI app',
              reason: 'Declined by bank',
              onTryAgain: () {},
              onOtherWay: () {},
              bottomInset: 34,
            ),
          ),
        ]),
      ),
    );

void main() {
  goldenBoth('screen-E7-payment-failed', const Size(393, 852), failed);
}
