// Payment didn't go through (Figma E7 537:22774, dark 537:22858): what
// Razorpay said, the refund note, the order; Try again / Pay another way.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:finnet/features/events/presentation/redesign/registration_result_view.dart';
import 'package:flutter/material.dart';

class PaymentFailedView extends StatelessWidget {
  const PaymentFailedView({
    super.key,
    required this.lede,
    required this.amount,
    required this.thumb,
    required this.eventName,
    required this.eventMeta,
    required this.triedWith,
    required this.reason,
    required this.onTryAgain,
    required this.onOtherWay,
    this.onBack,
    this.bottomInset,
  });

  static const tryAgainKey = ValueKey('payment-try-again');
  static const otherWayKey = ValueKey('payment-other-way');

  final String lede;
  final String amount;
  final Widget thumb;
  final String eventName;
  final String eventMeta;
  final String triedWith;
  final String? reason;
  final VoidCallback onTryAgain;
  final VoidCallback onOtherWay;
  final VoidCallback? onBack;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return ColoredBox(
      color: c.bg,
      child: MoaResultScaffold(
        title: 'Payment',
        onClose: onBack,
        top: 40,
        body: [
          Center(
            child: Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.vfBadBg, shape: BoxShape.circle),
              child: MoaIcon(MoaIcons.xCircle, size: 40, color: c.textError),
            ),
          ),
          Text('Payment didn’t go through', textAlign: TextAlign.center, style: MoaType.displayL.copyWith(color: c.ink)),
          Text(lede,
              textAlign: TextAlign.center, style: MoaType.fieldValue.copyWith(color: c.muted, height: 23 / 15)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s14, vertical: MoaSpace.s12),
            decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.md)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: MoaIcon(MoaIcons.info, size: 18, color: c.ink),
              ),
              const SizedBox(width: MoaSpace.s10),
              Expanded(
                child: Text(
                  'If $amount was debited, it’s refunded automatically to the same account within 5–7 working days.',
                  style: MoaType.bodyRelaxed.copyWith(color: c.ink),
                ),
              ),
            ]),
          ),
          MoaOutlinedCard(children: [
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(MoaRadius.md),
                child: SizedBox(width: 48, height: 48, child: thumb),
              ),
              const SizedBox(width: MoaSpace.s12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(eventName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
                  const SizedBox(height: 2),
                  Text(eventMeta, maxLines: 1, style: MoaType.small.copyWith(color: c.muted, height: 1.5)),
                ]),
              ),
            ]),
            MoaKeyValueRow('Amount', amount),
            MoaKeyValueRow('Tried with', triedWith),
            if (reason != null) MoaKeyValueRow('Reason', reason!),
          ]),
        ],
        foot: MoaStickyActions(
          primaryLabel: 'Try again',
          onPrimary: onTryAgain,
          primaryKey: tryAgainKey,
          secondaryLabel: 'Pay another way',
          onSecondary: onOtherWay,
          secondaryKey: otherWayKey,
          bottomInset: bottomInset,
        ),
      ),
    );
  }
}
