// Checkout (Figma E5 535:22295, dark 535:22407): the order, the way to pay
// and "Pay ₹499 with UPI". Razorpay's own standard sheet opens on Pay, at
// the way chosen here (approved difference: the sheet is Razorpay's).
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:flutter/material.dart';

/// A way to pay, and the method Razorpay's sheet opens at.
enum CheckoutMethod {
  upiApp('Any UPI app', 'Opens your UPI app to approve · fastest', MoaIcons.smartphone, 'upi', 'UPI'),
  upiId('UPI ID', 'yourname@bank', MoaIcons.wallet, 'upi', 'UPI'),
  card('Debit or credit card', null, MoaIcons.creditCard, 'card', 'card'),
  netbanking('Net banking', null, MoaIcons.building, 'netbanking', 'net banking');

  const CheckoutMethod(this.label, this.detail, this.icon, this.razorpay, this.short);
  final String label;
  final String? detail;
  final MoaIcons icon;
  final String razorpay;

  /// "Pay ₹499 with <short>".
  final String short;
}

/// One line of the order: what, and what it costs.
typedef CheckoutLine = (String label, String amount);

const _row = TextStyle(
  fontFamily: MoaFonts.sans,
  fontFamilyFallback: ['MoaSymbols'],
  fontSize: 14,
  height: 1.5,
  fontVariations: [FontVariation('opsz', 14.0), FontVariation('wght', 400)],
  leadingDistribution: TextLeadingDistribution.even,
);

const _total = TextStyle(
  fontFamily: MoaFonts.sans,
  fontFamilyFallback: ['MoaSymbols'],
  fontSize: 15,
  height: 19 / 15,
  fontWeight: FontWeight.w700,
  fontVariations: [FontVariation('opsz', 15.0), FontVariation('wght', 700)],
  leadingDistribution: TextLeadingDistribution.even,
);

const _caps = TextStyle(
  fontFamily: MoaFonts.sans,
  fontFamilyFallback: ['MoaSymbols'],
  fontSize: 12,
  height: 1.3,
  fontWeight: FontWeight.w700,
  fontVariations: [FontVariation('opsz', 12.0), FontVariation('wght', 700)],
  leadingDistribution: TextLeadingDistribution.even,
);

class CheckoutView extends StatelessWidget {
  const CheckoutView({
    super.key,
    required this.stepLabel,
    required this.thumb,
    required this.eventName,
    required this.eventMeta,
    required this.lines,
    required this.total,
    required this.method,
    required this.onMethod,
    required this.onPay,
    this.paying = false,
    this.onBack,
    this.bottomInset,
    this.android = false,
  });

  /// Platform=Android (E5A): the Android app bar.
  final bool android;

  static const payKey = ValueKey('checkout-pay');

  final String? stepLabel;
  final Widget thumb;
  final String eventName;
  final String eventMeta;
  final List<CheckoutLine> lines;
  final String total;
  final CheckoutMethod method;
  final ValueChanged<CheckoutMethod> onMethod;
  final VoidCallback? onPay;
  final bool paying;
  final VoidCallback? onBack;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bottom = bottomInset ?? MediaQuery.viewPaddingOf(context).bottom;
    return ColoredBox(
      color: c.bg,
      child: Column(children: [
        MoaAppBar(title: 'Checkout', inline: true, android: android, onBack: onBack),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, MoaSpace.s24),
            children: [
              if (stepLabel != null) ...[
                Text(stepLabel!,
                    style: MoaType.small.copyWith(
                        color: c.muted, fontWeight: FontWeight.w600, height: 1.4,
                        fontVariations: const [FontVariation('wght', 600)]).opsz),
                const SizedBox(height: MoaSpace.s20),
              ],
              MoaOutlinedCard(children: [
                Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(MoaRadius.md),
                    child: SizedBox(width: 56, height: 56, child: thumb),
                  ),
                  const SizedBox(width: MoaSpace.s12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(eventName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
                      const SizedBox(height: 2),
                      Text(eventMeta, style: MoaType.small.copyWith(color: c.muted, height: 1.5)),
                    ]),
                  ),
                ]),
                for (final (label, amount) in lines)
                  Row(children: [
                    Expanded(child: Text(label, style: _row.copyWith(color: c.muted))),
                    const SizedBox(width: MoaSpace.s8),
                    Text(amount, style: _row.copyWith(color: c.ink)),
                  ]),
                ColoredBox(color: c.line, child: const SizedBox(height: 1)),
                Row(children: [
                  Expanded(child: Text('Total', style: _total.copyWith(color: c.ink))),
                  Text(total, style: _total.copyWith(color: c.ink)),
                ]),
              ]),
              const SizedBox(height: MoaSpace.s20),
              Text('PAY WITH', style: _caps.copyWith(color: c.muted)),
              for (final m in CheckoutMethod.values) ...[
                const SizedBox(height: MoaSpace.s10),
                CheckoutMethodRow(method: m, selected: m == method, onTap: () => onMethod(m)),
              ],
              const SizedBox(height: MoaSpace.s20),
              Row(children: [
                MoaIcon(MoaIcons.lock, size: 14, color: c.muted),
                const SizedBox(width: MoaSpace.s8),
                Expanded(
                  child: Text('Encrypted payment · full refund if the club cancels',
                      style: MoaType.small.copyWith(color: c.muted, height: 1.5)),
                ),
              ]),
            ],
          ),
        ),
        _PayFoot(
          total: total,
          label: paying ? 'Opening…' : 'Pay $total with ${method.short}',
          onPay: paying ? null : onPay,
          bottom: bottom,
        ),
      ]),
    );
  }
}

/// A way to pay: 1 px ink border, radius 8, 14 in; lime when chosen, with a
/// filled radio on the right.
class CheckoutMethodRow extends StatelessWidget {
  const CheckoutMethodRow({super.key, required this.method, required this.selected, this.onTap});

  final CheckoutMethod method;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final fg = selected ? c.onAccent : c.ink;
    return Semantics(
      button: true,
      selected: selected,
      label: method.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(MoaSpace.s14),
          decoration: BoxDecoration(
            color: selected ? c.accent : c.bg,
            border: Border.all(color: selected ? c.onAccent : c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Row(children: [
            MoaIcon(method.icon, size: 20, color: fg),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(method.label, style: MoaType.labelStrong.copyWith(color: fg, height: 19 / 15)),
                if (method.detail != null) ...[
                  const SizedBox(height: 2),
                  Text(method.detail!,
                      style: MoaType.small.copyWith(color: selected ? fg : c.muted, height: 1.5)),
                ],
              ]),
            ),
            const SizedBox(width: MoaSpace.s12),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: fg,
                  width: selected ? 6 : 1.5,
                  strokeAlign: BorderSide.strokeAlignInside,
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PayFoot extends StatelessWidget {
  const _PayFoot({required this.total, required this.label, required this.onPay, required this.bottom});

  final String total;
  final String label;
  final VoidCallback? onPay;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Container(
      padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16, bottom + MoaSpace.s12),
      decoration: BoxDecoration(
        color: c.bg.withValues(alpha: 0.9),
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Row(children: [
        Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(height: 27, child: Text(total, style: MoaType.cardTitle.copyWith(color: c.ink))),
          SizedBox(height: 20, child: Text('Total', style: MoaType.postByline.copyWith(color: c.muted))),
        ]),
        const SizedBox(width: MoaSpace.s12),
        Expanded(
          child: MoaButton(
            key: CheckoutView.payKey,
            label: label,
            variant: MoaButtonVariant.ink,
            expand: true,
            onPressed: onPay,
          ),
        ),
      ]),
    );
  }
}
