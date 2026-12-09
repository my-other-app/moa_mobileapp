// Give a ticket back (Figma T6 548:25217 sheet, T7 548:25375 result), on
// `GET/POST /tickets/cancel/{token}` (backend batch 4 item 4). Built in the
// design system's sheet and result parts; Figma refs for T6/T7 were not
// exported yet (no goldens).
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_form.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/events/data/ticket_cancel_repository.dart';
import 'package:finnet/features/events/presentation/redesign/registration_result_view.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// ₹488.20 / ₹500 (no paise when whole).
String rupees(double v) =>
    '₹${v == v.roundToDouble() ? NumberFormat('#,##,##0', 'en_IN').format(v) : NumberFormat('#,##,##0.00', 'en_IN').format(v)}';

/// Why a ticket can't be given back, in the app's words (the server's codes).
String ticketCancelRefusal(String reason) => switch (reason) {
      'paid' => 'This ticket was paid for, so it can’t be cancelled here. Write to the organiser for a refund.',
      'started' => 'The event has started, so this ticket can’t be given back now.',
      'checked_in' => 'This ticket was used at the door already.',
      'already_cancelled' => 'This ticket was given back already.',
      'deadline' => 'The last day to cancel this paid ticket has passed. Write to the organiser if you can’t come.',
      'invalid' => 'This link is not valid.',
      TicketCancelRefused.refundFailed =>
        'Razorpay couldn’t make the refund just now, so your ticket stays. Try again in a little while.',
      _ => 'The organiser doesn’t take tickets back here. Write to them if you can’t come.',
    };

/// "Refundable until Fri 18 Dec, 9:00 AM (gateway fee kept)" (Q12's rule).
String refundableUntil(DateTime? until) => until == null
    ? 'Refundable until the event starts (gateway fee kept)'
    : 'Refundable until ${DateFormat('EEE d MMM, h:mm a').format(until)} (gateway fee kept)';

/// T6: the sheet's body, from plain data.
class TicketCancelSheetView extends StatelessWidget {
  const TicketCancelSheetView({
    super.key,
    required this.preview,
    required this.reason,
    required this.busy,
    required this.onCancel,
    required this.onKeep,
    this.error,
    this.bottomInset,
  });

  static const confirmKey = ValueKey('ticket-cancel-confirm');
  static const keepKey = ValueKey('ticket-cancel-keep');

  final TicketCancelPreview preview;
  final TextEditingController reason;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onKeep;
  final String? error;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final when = preview.startsAt == null ? null : DateFormat('EEE d MMM · h:mm a').format(preview.startsAt!);
    final subtitle = [preview.eventName ?? 'Your ticket', if (when != null) when].join(' · ');
    final refund = preview.refund;
    return MoaSheetFrame(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        MoaSheetHeader(title: 'Cancel ticket', subtitle: subtitle, onClose: onKeep),
        Padding(
          padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 0, MoaSpace.s16, MoaSpace.s16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!preview.cancellable)
              MoaInfoNote(ticketCancelRefusal(preview.reason ?? ''))
            else ...[
              Text(
                refund == null
                    ? 'Your place goes back to the club, so someone else can take it. This can’t be undone.'
                    : 'Your place goes back to the club and the money comes back to how you paid. This can’t be undone.',
                style: MoaType.bodyRelaxed.copyWith(color: c.text),
              ),
              if (refund != null) ...[
                const SizedBox(height: MoaSpace.s16),
                MoaOutlinedCard(gap: MoaSpace.s8, children: [
                  MoaKeyValueRow('You paid', rupees(refund.paid)),
                  MoaKeyValueRow('Gateway fee kept', rupees(refund.fee)),
                  MoaKeyValueRow('Back to you', rupees(refund.refund)),
                ]),
                const SizedBox(height: MoaSpace.s12),
                MoaInfoNote(refundableUntil(preview.paidCancelUntil ?? preview.startsAt)),
              ],
              const SizedBox(height: MoaSpace.s16),
              MoaTextField(
                label: 'Why can’t you come?',
                optional: true,
                controller: reason,
                maxLines: 3,
                minLines: 2,
              ),
            ],
            if (error != null) ...[
              const SizedBox(height: MoaSpace.s12),
              Text(error!, style: MoaType.small.copyWith(color: c.textError)),
            ],
          ]),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16,
              (bottomInset ?? MediaQuery.viewPaddingOf(context).bottom) + MoaSpace.s12),
          decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (preview.cancellable)
              MoaButton(
                key: confirmKey,
                label: busy ? 'Cancelling…' : 'Cancel my ticket',
                variant: MoaButtonVariant.danger,
                expand: true,
                onPressed: busy ? null : onCancel,
              ),
            if (preview.cancellable) const SizedBox(height: MoaSpace.s8),
            MoaButton(
              key: keepKey,
              label: preview.cancellable ? 'Keep my ticket' : 'Close',
              variant: MoaButtonVariant.ghost,
              expand: true,
              onPressed: busy ? null : onKeep,
            ),
          ]),
        ),
      ]),
    );
  }
}

/// T7: the ticket is given back.
class TicketCancelledView extends StatelessWidget {
  const TicketCancelledView({super.key, required this.eventName, this.refund, this.onBrowse, this.onClose});

  static const browseKey = ValueKey('ticket-cancelled-browse');

  final String eventName;
  final TicketRefundQuote? refund;
  final VoidCallback? onBrowse;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return ColoredBox(
      color: c.bg,
      child: MoaResultScaffold(
        title: 'Ticket',
        onClose: onClose,
        top: 40,
        body: [
          Center(
            child: Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.vfGoodBg, shape: BoxShape.circle),
              child: MoaIcon(MoaIcons.check, size: 40, color: c.vfGoodInk),
            ),
          ),
          Text('Ticket cancelled', textAlign: TextAlign.center, style: MoaType.displayL.copyWith(color: c.ink)),
          Text(
            'Your place at $eventName is free for someone else now. We’ve emailed you a note.',
            textAlign: TextAlign.center,
            style: MoaType.bodyRelaxed.copyWith(color: c.text),
          ),
          if (refund != null)
            MoaOutlinedCard(gap: MoaSpace.s8, children: [
              MoaKeyValueRow('Refund', rupees(refund!.refund)),
              MoaKeyValueRow('Gateway fee kept', rupees(refund!.fee)),
              Text('Back to how you paid, usually in 5–7 working days.',
                  style: MoaType.small.copyWith(color: c.muted)),
            ]),
        ],
        foot: MoaStickyActions(
          primaryLabel: 'Browse events',
          primaryKey: browseKey,
          onPrimary: onBrowse,
        ),
      ),
    );
  }
}

/// Opens T6 for [token]; on a cancel, T7 in its place. True when the ticket
/// was given back.
Future<bool> showTicketCancel(BuildContext context, String token) async {
  final done = await showModalBottomSheet<TicketCancelResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: moaSheetScrim,
    builder: (_) => MoaThemeScope(child: _TicketCancelSheet(token: token)),
  );
  if (done == null || !context.mounted) return false;
  return true;
}

class _TicketCancelSheet extends ConsumerStatefulWidget {
  const _TicketCancelSheet({required this.token});
  final String token;

  @override
  ConsumerState<_TicketCancelSheet> createState() => _TicketCancelSheetState();
}

class _TicketCancelSheetState extends ConsumerState<_TicketCancelSheet> {
  final _reason = TextEditingController();
  TicketCancelPreview? _preview;
  Object? _loadError;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final p = await ref.read(ticketCancelRepositoryProvider).preview(widget.token);
      if (mounted) setState(() => _preview = p);
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _cancel() async {
    final preview = _preview!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref.read(ticketCancelRepositoryProvider).cancel(widget.token, reason: _reason.text);
      if (!mounted) return;
      final nav = Navigator.of(context);
      nav.pop(result);
      await nav.push(MaterialPageRoute<void>(
        builder: (ctx) => MoaThemeScope(
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: TicketCancelledView(
                eventName: preview.eventName ?? 'the event',
                refund: result.refund ?? preview.refund,
                onClose: () => Navigator.of(ctx).maybePop(),
                onBrowse: () {
                  Navigator.of(ctx).maybePop();
                  GoRouter.maybeOf(ctx)?.go('/explore');
                },
              ),
            ),
          ),
        ),
      ));
    } on TicketCancelRefused catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = ticketCancelRefusal(e.reason);
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Couldn’t cancel the ticket. Check your connection and try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _preview;
    if (p == null) {
      final c = context.moa;
      return MoaSheetFrame(
        child: SizedBox(
          height: 200,
          child: Center(
            child: _loadError == null
                ? const AppSpinner()
                : Padding(
                    padding: const EdgeInsets.all(MoaSpace.s16),
                    child: Text('Couldn’t open this ticket’s cancel page. Try again later.',
                        textAlign: TextAlign.center, style: MoaType.bodyRelaxed.copyWith(color: c.text)),
                  ),
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: TicketCancelSheetView(
        preview: p,
        reason: _reason,
        busy: _busy,
        error: _error,
        onCancel: _cancel,
        onKeep: () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// `/tickets/cancel?t=` (the ticket email's "Give my ticket back" link) in
/// the app: T6 over a plain page; closing it, or T7's back, leaves.
class TicketCancelLinkPage extends StatelessWidget {
  const TicketCancelLinkPage({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context) {
    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        return Scaffold(
          backgroundColor: c.scrim,
          body: Align(
            alignment: Alignment.bottomCenter,
            child: token.isEmpty
                ? TicketCancelSheetView(
                    preview: const TicketCancelPreview(cancellable: false, reason: 'invalid'),
                    reason: TextEditingController(),
                    busy: false,
                    onCancel: () {},
                    onKeep: () => Navigator.of(context).maybePop(),
                  )
                : _TicketCancelSheet(token: token),
          ),
        );
      }),
    );
  }
}
