import 'package:flutter/material.dart';
import 'package:finnet/features/payments/payment_confirmation.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/payments/presentation/redesign/confirming_payment_view.dart';

export 'package:finnet/features/payments/presentation/redesign/confirming_payment_view.dart'
    show ConfirmingPaymentSummary;

/// Shows [ConfirmingPaymentDialog] while [work] -- confirming a payment
/// Razorpay took -- runs, and answers what it came to. Paid or removed
/// close it at once; still confirming leaves it up, saying so, until OK.
///
/// Drawn as a full screen in Figma E6's look (Q13); [summary] adds the
/// event and amount when the caller knows them.
Future<CheckoutResult> showConfirmingPayment(
    BuildContext context, Future<CheckoutResult> work,
    {ConfirmingPaymentSummary? summary}) async {
  if (!context.mounted) return work;
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = PageRouteBuilder<void>(
    fullscreenDialog: true,
    transitionDuration: const Duration(milliseconds: 200),
    reverseTransitionDuration: const Duration(milliseconds: 150),
    pageBuilder: (_, __, ___) =>
        ConfirmingPaymentDialog(work: work, summary: summary),
    transitionsBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
  );
  final closed = navigator.push(route);
  final CheckoutResult result;
  try {
    result = await work;
  } catch (_) {
    if (route.isActive) navigator.removeRoute(route);
    rethrow;
  }
  if (result == CheckoutResult.confirming) {
    // Up until the person has read it.
    await closed;
  } else if (route.isActive) {
    navigator.removeRoute(route);
  }
  return result;
}

/// "We're confirming your payment": over the screen while the app tells
/// the server about a payment Razorpay took, and keeps asking when the
/// answer doesn't come -- so nobody taps Pay again meanwhile. It can't be
/// left while it waits; when the payment is still being confirmed at the
/// end it says so, with OK.
class ConfirmingPaymentDialog extends StatelessWidget {
  const ConfirmingPaymentDialog({super.key, required this.work, this.summary});

  final Future<CheckoutResult> work;
  final ConfirmingPaymentSummary? summary;

  static const okKey = ValueKey('confirming-payment-ok');
  static const title = "We're confirming your payment";
  static const waiting = 'Razorpay says your payment went through. We are '
      "checking it now; this can take a few seconds. Please don't pay "
      'again.';

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CheckoutResult>(
      future: work,
      builder: (context, snapshot) {
        final stillConfirming =
            snapshot.connectionState == ConnectionState.done &&
                snapshot.data == CheckoutResult.confirming;
        final waitingNow = snapshot.connectionState != ConnectionState.done;
        return PopScope(
          canPop: stillConfirming,
          child: MoaThemeScope(
            child: Material(
              type: MaterialType.transparency,
              child: Padding(
                padding: EdgeInsets.only(
                    top: MediaQuery.viewPaddingOf(context).top),
                child: ConfirmingPaymentView(
                  title: title,
                  lede: stillConfirming ? paymentConfirmingMessage : waiting,
                  waiting: waitingNow,
                  summary: summary,
                  okKey: okKey,
                  onOk: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
