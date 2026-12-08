// Checkout — UPI first (Figma E5 535:22295, dark 535:22407), 393x852, with
// Figma's copy. The poster thumb is data (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/payments/presentation/redesign/checkout_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget checkout() => Builder(
      builder: (context) => SizedBox(
        width: 393,
        height: 852,
        child: Column(children: [
          const SizedBox(height: 54), // iOS status bar (system; masked)
          Expanded(
            child: CheckoutView(
              stepLabel: 'Step 3 of 3 · Pay',
              thumb: ColoredBox(color: context.moa.sunken),
              eventName: 'Oasis Hackathon 6.0',
              eventMeta: 'Fri 11 Dec · Tinkerspace Kochi',
              lines: const [('Student pass × 1', '₹499'), ('Platform fee', '₹0 for students')],
              total: '₹499',
              method: CheckoutMethod.upiApp,
              onMethod: (_) {},
              onPay: () {},
              bottomInset: 34,
            ),
          ),
        ]),
      ),
    );

// E5A: the Android frame (570:21197, dark 570:21302), 412x915. Figma's
// foot keeps the iPhone's 34 px under the button (the gesture bar overlays).
Widget checkoutAndroid() => Builder(
      builder: (context) => SizedBox(
        width: 412,
        height: 915,
        child: Column(children: [
          const SizedBox(height: 40), // Android status bar (system; masked)
          Expanded(
            child: CheckoutView(
              stepLabel: 'Step 3 of 3 · Pay',
              thumb: ColoredBox(color: context.moa.sunken),
              eventName: 'Oasis Hackathon 6.0',
              eventMeta: 'Fri 11 Dec · Tinkerspace Kochi',
              lines: const [('Student pass × 1', '₹499'), ('Platform fee', '₹0 for students')],
              total: '₹499',
              method: CheckoutMethod.upiApp,
              onMethod: (_) {},
              onPay: () {},
              bottomInset: 34,
              android: true,
            ),
          ),
        ]),
      ),
    );

void main() {
  goldenBoth('screen-E5-checkout', const Size(393, 852), checkout);
  goldenBoth('screen-E5A-checkout-android', const Size(412, 915), checkoutAndroid);
}
