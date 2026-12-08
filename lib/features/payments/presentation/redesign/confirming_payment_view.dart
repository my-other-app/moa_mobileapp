// "We're confirming your payment" in Figma E6's look (537:22657, dark
// 537:22740). E6 itself ("Waiting for your UPI app") is Razorpay's own
// screen with its standard checkout (Q13, approved difference); this is
// the app's part after it: Razorpay took the payment and the app checks
// it with the server.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:finnet/features/events/presentation/redesign/registration_result_view.dart';
import 'package:flutter/material.dart';

/// What is being paid for, shown under the lede when the caller knows it.
class ConfirmingPaymentSummary {
  const ConfirmingPaymentSummary({
    required this.eventName,
    this.eventMeta,
    this.thumb,
    this.amount,
    this.payingWith,
  });

  final String eventName;
  final String? eventMeta;
  final Widget? thumb;
  final String? amount;
  final String? payingWith;
}

class ConfirmingPaymentView extends StatelessWidget {
  const ConfirmingPaymentView({
    super.key,
    required this.title,
    required this.lede,
    required this.waiting,
    this.summary,
    this.onOk,
    this.okKey,
    this.bottomInset,
  });

  final String title;
  final String lede;

  /// Still asking the server: a "Checking now" row and no foot.
  final bool waiting;
  final ConfirmingPaymentSummary? summary;

  /// Shown when [waiting] is false (the answer didn't come in time).
  final VoidCallback? onOk;
  final Key? okKey;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final s = summary;
    return ColoredBox(
      color: c.bg,
      child: MoaResultScaffold(
        title: 'Payment',
        onClose: waiting ? () {} : onOk,
        top: 40,
        body: [
          Center(
            child: Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.subtle, shape: BoxShape.circle),
              child: MoaIcon(MoaIcons.clock, size: 40, color: c.ink),
            ),
          ),
          Text(title, textAlign: TextAlign.center, style: MoaType.displayL.copyWith(color: c.ink)),
          Text(lede,
              textAlign: TextAlign.center, style: MoaType.fieldValue.copyWith(color: c.muted, height: 23 / 15)),
          if (waiting)
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: c.muted),
              ),
              const SizedBox(width: MoaSpace.s8),
              Text('Checking with Razorpay', style: MoaType.body.copyWith(color: c.muted, height: 1.5)),
            ]),
          if (s != null)
            MoaOutlinedCard(children: [
              Row(children: [
                if (s.thumb != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(MoaRadius.md),
                    child: SizedBox(width: 48, height: 48, child: s.thumb),
                  ),
                  const SizedBox(width: MoaSpace.s12),
                ],
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.eventName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
                    if (s.eventMeta != null) ...[
                      const SizedBox(height: 2),
                      Text(s.eventMeta!, maxLines: 1, style: MoaType.small.copyWith(color: c.muted, height: 1.5)),
                    ],
                  ]),
                ),
              ]),
              if (s.amount != null) MoaKeyValueRow('Amount', s.amount!),
              if (s.payingWith != null) MoaKeyValueRow('Paying with', s.payingWith!),
            ]),
        ],
        foot: waiting
            ? const SizedBox.shrink()
            : MoaStickyActions(
                primaryLabel: 'OK',
                onPrimary: onOk,
                primaryKey: okKey,
                bottomInset: bottomInset,
              ),
      ),
    );
  }
}
