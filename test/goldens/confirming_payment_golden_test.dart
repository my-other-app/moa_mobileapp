// The app's "confirming your payment" screen in Figma E6's look (E6 itself
// is Razorpay's own screen, Q13), 393x852. No Figma ref: the copy is ours.
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/payments/presentation/redesign/confirming_payment_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget confirming({required bool waiting}) => Builder(
      builder: (context) => SizedBox(
        width: 393,
        height: 852,
        child: Column(children: [
          const SizedBox(height: 54),
          Expanded(
            child: ConfirmingPaymentView(
              title: "We're confirming your payment",
              lede: waiting
                  ? "Razorpay says your payment went through. We are checking it now; this can take a few seconds. Please don't pay again."
                  : 'Your payment is still being confirmed. Check back in a few minutes.',
              waiting: waiting,
              summary: ConfirmingPaymentSummary(
                eventName: 'Oasis Hackathon 6.0',
                eventMeta: 'Fri 11 Dec · Tinkerspace Kochi',
                thumb: ColoredBox(color: context.moa.sunken),
                amount: '₹499',
                payingWith: 'UPI',
              ),
              onOk: () {},
              bottomInset: 34,
            ),
          ),
        ]),
      ),
    );

void main() {
  goldenBoth('app-E6-confirming-payment', const Size(393, 852), () => confirming(waiting: false));
}
