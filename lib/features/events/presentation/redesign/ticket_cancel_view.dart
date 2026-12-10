// Give a ticket back (Figma T6 548:25217 sheet, T7 548:25375 result), on
// `GET/POST /tickets/cancel/{token}` (the email link, batch 4 item 4) or,
// signed in, `/tickets/cancel/mine/{code}` (batch 10).
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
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
import 'package:url_launcher/url_launcher.dart';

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
      'transferred_paid' =>
        'This paid ticket was transferred, so it can’t be cancelled here. The organiser can cancel it for you.',
      TicketCancelRefused.refundFailed =>
        'Razorpay couldn’t make the refund just now, so your ticket stays. Try again in a little while.',
      _ => 'The organiser doesn’t take tickets back here. Write to them if you can’t come.',
    };

/// "Refundable until Fri 18 Dec, 9:00 AM (gateway fee kept)" (Q12's rule).
String refundableUntil(DateTime? until) => until == null
    ? 'Refundable until the event starts (gateway fee kept)'
    : 'Refundable until ${DateFormat('EEE d MMM, h:mm a').format(until)} (gateway fee kept)';

/// T6's reason chips; the picked one is sent as the cancel's `reason`.
const ticketCancelReasons = ['Can’t make it', 'Exam clash', 'Plans changed', 'Other'];

/// T6's refund box: the ticket's line, the fee line, what comes back.
typedef TicketRefundLines = ({String ticket, String price, String fee, String back});

/// The refund box's lines from the server's quote: "₹0 · free until 21 Jan"
/// when nothing is kept, else the gateway's fee.
TicketRefundLines refundLines(TicketRefundQuote q, {String? ticketType, DateTime? until}) => (
      ticket: (ticketType ?? '').trim().isEmpty ? 'Ticket' : ticketType!.trim(),
      price: rupees(q.paid),
      fee: q.fee > 0
          ? '${rupees(q.fee)} · gateway fee'
          : until == null
              ? rupees(0)
              : '${rupees(0)} · free until ${DateFormat('d MMM').format(until)}',
      back: rupees(q.refund),
    );

/// T6 (Figma 548:25217, dark 548:25337): "Cancel your ticket?" — the refund
/// box for a paid ticket, a note, the reason chips; Keep ticket | Cancel ticket.
class TicketCancelSheetView extends StatelessWidget {
  const TicketCancelSheetView({
    super.key,
    required this.subtitle,
    required this.cancellable,
    this.refusal,
    this.refund,
    this.note,
    this.reason,
    this.onReason,
    this.other,
    required this.busy,
    required this.onCancel,
    required this.onKeep,
    this.error,
    this.bottomInset,
    this.expand = false,
  });

  static const confirmKey = ValueKey('ticket-cancel-confirm');
  static const keepKey = ValueKey('ticket-cancel-keep');

  final String subtitle;
  final bool cancellable;

  /// Why it can't be given back (shown in place of the form).
  final String? refusal;
  final TicketRefundLines? refund;
  final String? note;

  /// The picked chip ([ticketCancelReasons]); "Other" opens [other].
  final String? reason;
  final ValueChanged<String?>? onReason;
  final TextEditingController? other;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onKeep;
  final String? error;
  final double? bottomInset;

  /// Fill the height given (the golden's fixed frame) instead of hugging.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    Widget row(String label, String value, {bool total = false}) => SizedBox(
          height: total ? 19 : 21,
          child: Row(children: [
            Text(label,
                style: total
                    ? MoaType.postTitle.copyWith(color: c.ink, height: 19 / 15)
                    : MoaType.bodyRelaxed.copyWith(color: c.muted)),
            const SizedBox(width: MoaSpace.s8),
            Expanded(
              child: Text(value,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: total
                      ? MoaType.postTitle.copyWith(color: c.ink, height: 19 / 15)
                      : MoaType.bodyStrong.copyWith(color: c.ink)),
            ),
          ]),
        );
    final r = refund;
    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 4, MoaSpace.s16, MoaSpace.s16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!cancellable)
          MoaInfoNote(refusal ?? ticketCancelRefusal(''))
        else ...[
          if (r != null) ...[
            Container(
              padding: const EdgeInsets.all(MoaSpace.s16),
              decoration: BoxDecoration(
                border: Border.all(color: c.ink),
                borderRadius: BorderRadius.circular(MoaRadius.xl),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                row(r.ticket, r.price),
                const SizedBox(height: MoaSpace.s10),
                row('Cancellation fee', r.fee),
                const SizedBox(height: MoaSpace.s10),
                Container(height: 1, color: c.line),
                const SizedBox(height: MoaSpace.s10),
                row('You get back', r.back, total: true),
              ]),
            ),
            const SizedBox(height: MoaSpace.s16),
          ],
          if (note != null) ...[
            MoaInfoNote(note!),
            const SizedBox(height: MoaSpace.s16),
          ],
          Text('Why are you cancelling? (optional)', style: MoaType.bodyStrong.copyWith(color: c.ink)),
          const SizedBox(height: MoaSpace.s8),
          Wrap(spacing: MoaSpace.s8, runSpacing: MoaSpace.s8, children: [
            for (final label in ticketCancelReasons)
              MoaChip(
                label: label,
                selected: reason == label,
                onTap: onReason == null || busy ? null : () => onReason!(reason == label ? null : label),
              ),
          ]),
          if (reason == ticketCancelReasons.last && other != null) ...[
            const SizedBox(height: MoaSpace.s12),
            MoaTextField(label: 'Tell the club', optional: true, controller: other, maxLines: 3, minLines: 2),
          ],
        ],
        if (error != null) ...[
          const SizedBox(height: MoaSpace.s12),
          Text(error!, style: MoaType.small.copyWith(color: c.textError)),
        ],
      ]),
    );
    final foot = Container(
      padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16,
          (bottomInset ?? MediaQuery.viewPaddingOf(context).bottom) + MoaSpace.s8),
      decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
      child: Row(children: [
        // Figma's two buttons hug to 178 | 175 on 393.
        Expanded(
          flex: 178,
          child: MoaButton(
            key: keepKey,
            label: cancellable ? 'Keep ticket' : 'Close',
            variant: MoaButtonVariant.ghost,
            expand: true,
            onPressed: busy ? null : onKeep,
          ),
        ),
        if (cancellable) ...[
          const SizedBox(width: MoaSpace.s8),
          Expanded(
            flex: 175,
            child: MoaButton(
              key: confirmKey,
              label: busy ? 'Cancelling…' : 'Cancel ticket',
              variant: MoaButtonVariant.danger,
              expand: true,
              onPressed: busy ? null : onCancel,
            ),
          ),
        ],
      ]),
    );
    return MoaSheetFrame(
      child: Column(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: [
        MoaSheetHeader(title: 'Cancel your ticket?', subtitle: subtitle, onClose: onKeep),
        if (expand) Expanded(child: content) else Flexible(child: content),
        foot,
      ]),
    );
  }
}

/// T7 (Figma 548:25375, dark 548:25461): "Ticket cancelled", the refund's
/// steps for a paid ticket; Back to my tickets / Need help with a refund?
class TicketCancelledView extends StatelessWidget {
  const TicketCancelledView({
    super.key,
    required this.eventName,
    this.refund,
    this.cancelledAt,
    this.refundLine,
    this.reachesBy,
    this.onTickets,
    this.onHelp,
    this.onClose,
    this.bottomInset,
  });

  static const ticketsKey = ValueKey('ticket-cancelled-tickets');
  static const helpKey = ValueKey('ticket-cancelled-help');

  final String eventName;

  /// "₹499" coming back; null for a free ticket (no refund steps).
  final String? refund;

  /// "Today, 4:18 PM".
  final String? cancelledAt;

  /// "₹499 to nikhil@okaxis · Ref RFD-55K2" (the app knows the amount only).
  final String? refundLine;

  /// "By Thu 24 Dec".
  final String? reachesBy;
  final VoidCallback? onTickets;
  final VoidCallback? onHelp;
  final VoidCallback? onClose;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return ColoredBox(
      color: c.bg,
      child: MoaResultScaffold(
        onClose: onClose,
        top: 32,
        body: [
          Center(
            child: Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.subtle, shape: BoxShape.circle),
              child: MoaIcon(MoaIcons.checkCircle, size: 40, color: c.ink),
            ),
          ),
          Text('Ticket cancelled', textAlign: TextAlign.center, style: MoaType.displayL.copyWith(color: c.ink)),
          Text(
            refund == null
                ? 'Your spot at $eventName is released.'
                : 'Your spot at $eventName is released. $refund is on its way back.',
            textAlign: TextAlign.center,
            style: MoaType.fieldValue.copyWith(color: c.muted, height: 23 / 15),
          ),
          if (refund != null)
            MoaOutlinedCard(children: [
              Text('REFUND', style: MoaType.cardKicker.copyWith(color: c.muted)),
              MoaStepRow(state: MoaStepState.done, title: 'Ticket cancelled', subtitle: cancelledAt),
              MoaStepRow(state: MoaStepState.done, title: 'Refund started', subtitle: refundLine),
              MoaStepRow(state: MoaStepState.current, title: 'Reaches your account', subtitle: reachesBy),
            ]),
        ],
        foot: MoaStickyActions(
          primaryLabel: 'Back to my tickets',
          primaryKey: ticketsKey,
          onPrimary: onTickets,
          secondaryLabel: refund == null ? null : 'Need help with a refund?',
          secondaryKey: helpKey,
          onSecondary: onHelp,
          solidInDark: true,
          bottomInset: bottomInset,
        ),
      ),
    );
  }
}

/// Opens T6 for [target] (a [TicketCancelRef], or the email link's token);
/// on a cancel, T7 in its place. True when the ticket was given back.
/// [ticketType] names the refund box's first line ("Student pass").
Future<bool> showTicketCancel(BuildContext context, Object target, {String? ticketType}) async {
  final done = await showModalBottomSheet<TicketCancelResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: moaSheetScrim,
    builder: (_) => MoaThemeScope(child: _TicketCancelSheet(target: target, ticketType: ticketType)),
  );
  return done != null;
}

class _TicketCancelSheet extends ConsumerStatefulWidget {
  const _TicketCancelSheet({required this.target, this.ticketType});
  final Object target;
  final String? ticketType;

  @override
  ConsumerState<_TicketCancelSheet> createState() => _TicketCancelSheetState();
}

class _TicketCancelSheetState extends ConsumerState<_TicketCancelSheet> {
  final _other = TextEditingController();
  TicketCancelPreview? _preview;
  Object? _loadError;
  bool _busy = false;
  String? _error;
  String? _reason;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final p = await ref.read(ticketCancelRepositoryProvider).preview(widget.target);
      if (mounted) setState(() => _preview = p);
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  String? get _reasonText {
    if (_reason == null) return null;
    final other = _other.text.trim();
    if (_reason == ticketCancelReasons.last && other.isNotEmpty) return other;
    return _reason;
  }

  Future<void> _cancel() async {
    final preview = _preview!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref.read(ticketCancelRepositoryProvider).cancel(widget.target, reason: _reasonText);
      if (!mounted) return;
      final nav = Navigator.of(context);
      final at = DateTime.now();
      final refund = result.refund ?? preview.refund;
      nav.pop(result);
      await nav.push(MaterialPageRoute<void>(
        builder: (ctx) => MoaThemeScope(
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: TicketCancelledView(
                eventName: preview.eventName ?? 'the event',
                refund: refund == null ? null : rupees(refund.refund),
                cancelledAt: 'Today, ${DateFormat('h:mm a').format(at)}',
                refundLine: refund == null ? null : '${rupees(refund.refund)} to the account you paid from',
                // Razorpay's usual 5–7 working days: about 9 calendar days.
                reachesBy: 'By ${DateFormat('EEE d MMM').format(at.add(const Duration(days: 9)))}',
                onClose: () => Navigator.of(ctx).maybePop(),
                onTickets: () {
                  Navigator.of(ctx).maybePop();
                  GoRouter.maybeOf(ctx)?.go('/events');
                },
                onHelp: () {
                  final mail = preview.organiserEmail;
                  if (mail == null) return;
                  launchUrl(Uri(scheme: 'mailto', path: mail, queryParameters: {
                    'subject': 'Refund for ${preview.eventName ?? 'my ticket'}',
                  }));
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
    final when = p.startsAt == null ? null : DateFormat('EEE d MMM').format(p.startsAt!);
    final refund = p.refund;
    final until = p.paidCancelUntil ?? p.cancelDeadline;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: TicketCancelSheetView(
        subtitle: [p.eventName ?? 'Your ticket', if (when != null) when].join(' · '),
        cancellable: p.cancellable,
        refusal: p.cancellable ? null : ticketCancelRefusal(p.reason ?? ''),
        refund: refund == null ? null : refundLines(refund, ticketType: widget.ticketType, until: until),
        note: refund == null
            ? 'Your spot goes back to the club, so someone else can take it. This can’t be undone.'
            : refund.note ?? '${refundableUntil(until)}. Refund goes to the account you paid from, in 5–7 working days.',
        reason: _reason,
        onReason: (r) => setState(() => _reason = r),
        other: _other,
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
                    subtitle: 'Your ticket',
                    cancellable: false,
                    refusal: ticketCancelRefusal('invalid'),
                    busy: false,
                    onCancel: () {},
                    onKeep: () => Navigator.of(context).maybePop(),
                  )
                : _TicketCancelSheet(target: TicketCancelRef.token(token)),
          ),
        );
      }),
    );
  }
}
