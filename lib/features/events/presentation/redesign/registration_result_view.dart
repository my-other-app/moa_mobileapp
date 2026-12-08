// Figma E8 "You're in" (537:22891, dark 537:22991) and E9 "Request sent"
// (537:23031, dark 537:23115): what the app shows once a registration is
// made, or sent to a club that reviews each one. Plain data; the pages feed
// them (RegSuccessfullPage, RegistrationRequestPage).
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:flutter/material.dart';

/// A close-only bar over a scrolling body, with a sticky foot.
/// The result screens' frame: bar, scrolling body (20 apart), sticky foot.
class MoaResultScaffold extends StatelessWidget {
  const MoaResultScaffold(
      {super.key, required this.body, required this.foot, this.onClose, this.top = MoaSpace.s16, this.title});

  /// A titled bar with back (E7 "Payment"); null: the close-only bar.
  final String? title;

  final List<Widget> body;
  final Widget foot;
  final VoidCallback? onClose;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Column(children: [
        if (title != null)
          MoaAppBar(title: title!, inline: true, onBack: onClose)
        else
        MoaAppBar(
          title: '',
          showBack: false,
          action: MoaIcons.x,
          actionLabel: 'Close',
          onAction: onClose ?? () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(MoaSpace.s16, top, MoaSpace.s16, 171),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final (i, w) in body.indexed) ...[if (i > 0) const SizedBox(height: MoaSpace.s20), w],
            ]),
          ),
        ),
      ]),
      Positioned(left: 0, right: 0, bottom: 0, child: foot),
    ]);
  }
}

/// E8: "Woohoo! You're officially in!", the ticket's summary, a tip.
class RegistrationDoneView extends StatelessWidget {
  const RegistrationDoneView({
    super.key,
    this.email,
    required this.thumb,
    required this.eventName,
    this.eventMeta,
    required this.rows,
    required this.onViewTicket,
    this.onAddToCalendar,
    this.onClose,
    this.bottomInset,
  });

  final String? email;
  final Widget thumb;
  final String eventName;
  final String? eventMeta;
  final List<(String, String)> rows;
  final VoidCallback? onViewTicket;
  final VoidCallback? onAddToCalendar;
  final VoidCallback? onClose;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return MoaResultScaffold(
      onClose: onClose,
      body: [
        Container(
          padding: const EdgeInsets.all(MoaSpace.s20),
          decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.xl)),
          child: Column(children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.inkSurface, shape: BoxShape.circle),
              child: MoaIcon(MoaIcons.check, size: 36, color: c.onInk),
            ),
            const SizedBox(height: MoaSpace.s12),
            Text('Woohoo! You’re officially in!',
                textAlign: TextAlign.center, style: MoaType.displayL.copyWith(color: c.onAccent)),
            const SizedBox(height: MoaSpace.s12),
            Text(
              email == null ? 'Your ticket is ready.' : 'We’ve emailed the ticket to $email too.',
              textAlign: TextAlign.center,
              style: MoaType.bodyRelaxed.copyWith(color: c.onAccent),
            ),
          ]),
        ),
        MoaOutlinedCard(children: [
          Row(children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(MoaRadius.md),
                child: SizedBox(width: 48, height: 48, child: thumb)),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(eventName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
                if (eventMeta != null) ...[
                  const SizedBox(height: MoaSpace.s2),
                  Text(eventMeta!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MoaType.postByline.copyWith(color: c.muted)),
                ],
              ]),
            ),
          ]),
          Container(height: 1, color: c.line),
          for (final (label, value) in rows) MoaKeyValueRow(label, value),
        ]),
        Row(children: [
          MoaIcon(MoaIcons.qrCode, size: 16, color: c.muted),
          const SizedBox(width: MoaSpace.s10),
          Expanded(
            child: Text('Show the QR on your ticket at the entrance. It works offline.',
                style: MoaType.postByline.copyWith(color: c.muted)),
          ),
        ]),
      ],
      foot: MoaStickyActions(
        primaryLabel: 'View ticket',
        onPrimary: onViewTicket,
        primaryKey: const ValueKey('done-view-ticket'),
        secondaryLabel: onAddToCalendar == null ? null : 'Add to calendar',
        onSecondary: onAddToCalendar,
        secondaryKey: const ValueKey('done-add-calendar'),
        bottomInset: bottomInset,
      ),
    );
  }
}

/// One step of E9's "What happens next".
class RequestStep {
  const RequestStep(this.state, this.title, [this.subtitle]);

  final MoaStepState state;
  final String title;
  final String? subtitle;
}

/// E9: "Request sent!", what the club does, what happens next.
class RequestSentView extends StatelessWidget {
  const RequestSentView({
    super.key,
    required this.lede,
    required this.steps,
    required this.onBrowse,
    this.onWithdraw,
    this.onClose,
    this.bottomInset,
    this.withdrawKey,
  });

  final String lede;
  final List<RequestStep> steps;
  final VoidCallback onBrowse;
  final VoidCallback? onWithdraw;
  final VoidCallback? onClose;
  final double? bottomInset;
  final Key? withdrawKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return MoaResultScaffold(
      onClose: onClose,
      top: 40,
      body: [
        Center(
          child: Container(
            width: 88,
            height: 88,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.subtle, shape: BoxShape.circle),
            child: MoaIcon(MoaIcons.send, size: 40, color: c.ink),
          ),
        ),
        Text('Request sent!', textAlign: TextAlign.center, style: MoaType.displayL.copyWith(color: c.ink)),
        Text(lede, textAlign: TextAlign.center, style: MoaType.fieldValue.copyWith(color: c.muted)),
        MoaOutlinedCard(children: [
          Text('What happens next'.toUpperCase(),
              style: MoaType.cardKicker.copyWith(color: c.muted, height: 16 / 12)),
          for (final s in steps) MoaStepRow(state: s.state, title: s.title, subtitle: s.subtitle),
        ]),
      ],
      foot: MoaStickyActions(
        primaryLabel: 'Browse more events',
        onPrimary: onBrowse,
        primaryKey: const ValueKey('request-browse'),
        secondaryLabel: onWithdraw == null ? null : 'Withdraw request',
        onSecondary: onWithdraw,
        secondaryKey: withdrawKey,
        bottomInset: bottomInset,
      ),
    );
  }
}
