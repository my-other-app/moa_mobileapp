// The app's checkout (Figma E5): the order and the way to pay, then
// Razorpay's standard sheet at that way. Pops the checkout's outcome; null
// when the person goes back without paying (their place stays held).
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/error/either.dart';
import 'package:finnet/features/events/domain/event_page_rules.dart';
import 'package:finnet/features/events/presentation/providers/event_page_provider.dart';
import 'package:finnet/features/payments/payment_confirmation.dart';
import 'package:finnet/features/payments/presentation/redesign/checkout_view.dart';
import 'package:finnet/features/payments/presentation/redesign/payment_failed_view.dart';
import 'package:finnet/shared/widgets/event_poster_image.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({
    super.key,
    required this.eventId,
    required this.eventName,
    required this.lines,
    required this.total,
    required this.pay,
    this.stepLabel,
  });

  final int eventId;
  final String? eventName;
  final List<CheckoutLine> lines;
  final String total;
  final String? stepLabel;

  /// Opens Razorpay at the method chosen; the checkout's answer.
  /// [declined] hears Razorpay's reason when a payment is tried and refused.
  final Future<Result<CheckoutResult>> Function(
      CheckoutMethod method, void Function(String? reason) declined) pay;

  static Future<Result<CheckoutResult>?> open(BuildContext context, CheckoutPage page) =>
      Navigator.of(context).push<Result<CheckoutResult>>(MaterialPageRoute(builder: (_) => page));

  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  CheckoutMethod _method = CheckoutMethod.upiApp;
  bool _paying = false;

  /// Tried and refused: Razorpay's reason ('' when it gave none). Shows E7.
  String? _declined;

  Future<void> _pay() async {
    String? declined;
    setState(() {
      _paying = true;
      _declined = null;
    });
    final outcome = await widget.pay(_method, (reason) => declined = reason ?? '');
    if (!mounted) return;
    setState(() {
      _paying = false;
      _declined = declined;
    });
    if (declined != null && outcome.isRight && outcome.right == CheckoutResult.notCompleted) return;
    // Razorpay's sheet closed without a payment: stay, to try again or
    // another way; anything else goes back to the form to act on.
    if (outcome.isRight && outcome.right == CheckoutResult.notCompleted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Payment not completed. Your place is held — try again or pick another way.')));
      return;
    }
    Navigator.of(context).pop(outcome);
  }

  @override
  Widget build(BuildContext context) {
    final page = ref.watch(eventPageDetailsProvider('${widget.eventId}')).valueOrNull;
    final start = page?.startsAt;
    final online = page?.isOnline ?? false;
    final place = online ? 'Online' : page?.locationName;
    final meta = [if (start != null) eventTileDate(start), if (place != null && place.isNotEmpty) place].join(' · ');
    return MoaThemeScope(
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: context.moa.bg,
          body: SafeArea(
            bottom: false,
            child: _declined != null
                ? PaymentFailedView(
                    lede: 'The payment didn’t complete. Your spot is still held — try again or pay another way.',
                    amount: widget.total,
                    thumb: EventPosterImage(
                        eventId: widget.eventId, startsAt: start, isOnline: online, slot: PosterSlot.thumb),
                    eventName: widget.eventName ?? page?.name ?? 'Event',
                    eventMeta: meta,
                    triedWith: _method.label,
                    reason: _declined!.isEmpty ? null : _declined,
                    onTryAgain: _pay,
                    onOtherWay: () => setState(() => _declined = null),
                    onBack: () => setState(() => _declined = null),
                  )
                : CheckoutView(
              stepLabel: widget.stepLabel,
              thumb: EventPosterImage(
                  eventId: widget.eventId, startsAt: start, isOnline: online, slot: PosterSlot.thumb),
              eventName: widget.eventName ?? page?.name ?? 'Event',
              eventMeta: meta,
              lines: widget.lines,
              total: widget.total,
              method: _method,
              onMethod: (m) => setState(() => _method = m),
              onPay: _pay,
              paying: _paying,
              onBack: () => Navigator.of(context).pop(),
              android: defaultTargetPlatform == TargetPlatform.android,
            ),
          ),
        ),
      ),
    );
  }
}
