// Pass a ticket on (backend batch 14): the holder's sheet from the ticket's
// ⋮ menu, and the page the emailed link opens for the person taking it
// (`/tickets/transfer?t=`). No Figma frame: built from the design system's
// sheet (T6's) and result pieces.
//
// Owner rules (10 Dec): once only, by email; the club can switch it off; the
// cutoff is final; speaker and staff tickets can't move; a transferred paid
// ticket can't be self-cancelled (the organiser can cancel it).
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_form.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/events/data/ticket_transfer_repository.dart';
import 'package:finnet/features/events/domain/ticket_transfer.dart';
import 'package:finnet/features/events/presentation/redesign/registration_result_view.dart';
import 'package:finnet/features/events/presentation/widgets/question_fields.dart';
import 'package:finnet/app/router/route_access.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

String _when(DateTime t) => DateFormat('EEE d MMM, h:mm a').format(t);

/// The holder's sheet, from plain data: the form (email, name), the open
/// offer (with Withdraw), or why the ticket can't move.
class TicketTransferSheetView extends StatelessWidget {
  const TicketTransferSheetView({
    super.key,
    required this.subtitle,
    required this.state,
    required this.email,
    required this.name,
    required this.busy,
    required this.onSend,
    required this.onWithdraw,
    required this.onClose,
    this.error,
    this.bottomInset,
  });

  static const sendKey = ValueKey('ticket-transfer-send');
  static const withdrawKey = ValueKey('ticket-transfer-withdraw');
  static const emailKey = ValueKey('ticket-transfer-email');

  final String subtitle;
  final TicketTransferState state;
  final TextEditingController email;
  final TextEditingController name;
  final bool busy;
  final VoidCallback onSend;
  final VoidCallback onWithdraw;
  final VoidCallback onClose;
  final String? error;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final pending = state.pending;
    final canSend = state.canTransfer && pending == null;
    final rules = [
      'A ticket can be transferred once.',
      if (state.cutoffAt != null) 'They must accept by ${_when(state.cutoffAt!)}.',
      'Your ticket stops working when they accept: they get a new one.',
    ].join(' ');
    final body = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 4, MoaSpace.s16, MoaSpace.s16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (pending != null) ...[
          MoaOutlinedCard(children: [
            MoaStepRow(state: MoaStepState.done, title: 'Sent to ${pending.to}', subtitle: pending.toName),
            MoaStepRow(
              state: MoaStepState.current,
              title: 'Waiting for them to accept',
              subtitle: pending.expiresAt == null ? null : 'The link expires ${_when(pending.expiresAt!)}',
            ),
          ]),
          const SizedBox(height: MoaSpace.s16),
          const MoaInfoNote('Your ticket still works until they accept. Withdraw it if you changed your mind.'),
        ] else if (canSend) ...[
          Text('Can’t make it? Give your place to a friend. They get an email to accept the ticket.',
              style: MoaType.bodyRelaxed.copyWith(color: c.text)),
          const SizedBox(height: MoaSpace.s16),
          MoaTextField(
            fieldKey: emailKey,
            label: 'Their email',
            controller: email,
            hint: 'name@example.com',
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: MoaSpace.s12),
          MoaTextField(label: 'Their name', optional: true, controller: name),
          const SizedBox(height: MoaSpace.s16),
          MoaInfoNote(rules),
        ] else
          MoaInfoNote(ticketTransferRefusal(state.refusal)),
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
        Expanded(
          child: MoaButton(
            label: 'Close',
            variant: MoaButtonVariant.ghost,
            expand: true,
            onPressed: busy ? null : onClose,
          ),
        ),
        if (pending != null || canSend) ...[
          const SizedBox(width: MoaSpace.s8),
          Expanded(
            child: pending != null
                ? MoaButton(
                    key: withdrawKey,
                    label: busy ? 'Withdrawing…' : 'Withdraw',
                    variant: MoaButtonVariant.danger,
                    expand: true,
                    onPressed: busy ? null : onWithdraw,
                  )
                : MoaButton(
                    key: sendKey,
                    label: busy ? 'Sending…' : 'Send ticket',
                    icon: MoaIcons.send,
                    variant: MoaButtonVariant.ink,
                    expand: true,
                    onPressed: busy ? null : onSend,
                  ),
          ),
        ],
      ]),
    );
    return MoaSheetFrame(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        MoaSheetHeader(title: 'Transfer ticket', subtitle: subtitle, onClose: onClose),
        Flexible(child: body),
        foot,
      ]),
    );
  }
}

/// Opens the holder's transfer sheet for [code]. True when something
/// changed (an offer sent or withdrawn), so the ticket can read itself again.
Future<bool> showTicketTransfer(BuildContext context, String code, {required String subtitle}) async {
  final changed = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: moaSheetScrim,
    builder: (_) => MoaThemeScope(child: _TransferSheet(code: code, subtitle: subtitle)),
  );
  return changed ?? false;
}

class _TransferSheet extends ConsumerStatefulWidget {
  const _TransferSheet({required this.code, required this.subtitle});
  final String code;
  final String subtitle;

  @override
  ConsumerState<_TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends ConsumerState<_TransferSheet> {
  final _email = TextEditingController();
  final _name = TextEditingController();
  TicketTransferState? _state;
  bool _loading = true;
  bool _busy = false;
  bool _changed = false;
  String? _error;

  /// One client_ref per sheet: a repeated tap is the same offer.
  final _clientRef = TicketTransferRepository.newClientRef();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await ref.read(ticketTransferRepositoryProvider).state(widget.code);
      if (mounted) {
        setState(() {
          _state = s;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Couldn’t read this ticket. Check your connection and try again.';
        });
      }
    }
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() => _error = 'Enter their email address.');
      return;
    }
    await _run(() async {
      await ref
          .read(ticketTransferRepositoryProvider)
          .start(widget.code, email: email, name: _name.text, clientRef: _clientRef);
    });
  }

  Future<void> _withdraw() => _run(() => ref.read(ticketTransferRepositoryProvider).withdraw(widget.code));

  Future<void> _run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      _changed = true;
      final s = await ref.read(ticketTransferRepositoryProvider).state(widget.code);
      if (mounted) setState(() => _state = s);
    } on TicketTransferRefused catch (e) {
      if (mounted) setState(() => _error = ticketTransferRefusal(e.reason));
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t reach MyOtherApp. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _state;
    if (s == null) {
      final c = context.moa;
      return MoaSheetFrame(
        child: SizedBox(
          height: 200,
          child: Center(
            child: _loading
                ? const AppSpinner()
                : Padding(
                    padding: const EdgeInsets.all(MoaSpace.s16),
                    child: Text(_error ?? 'Transfers aren’t available for this ticket.',
                        textAlign: TextAlign.center, style: MoaType.bodyRelaxed.copyWith(color: c.text)),
                  ),
          ),
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: TicketTransferSheetView(
        subtitle: widget.subtitle,
        state: s,
        email: _email,
        name: _name,
        busy: _busy,
        error: _error,
        onSend: _send,
        onWithdraw: _withdraw,
        onClose: () => Navigator.of(context).pop(_changed),
      ),
    );
  }
}

/// `/tickets/transfer?t=`: the person a ticket was offered to takes it.
/// Signed in under the invited address, it becomes theirs; signed out (or
/// under another address) they can take it as a guest.
class TransferAcceptPage extends ConsumerStatefulWidget {
  const TransferAcceptPage({super.key, required this.token});

  final String token;

  static const acceptKey = ValueKey('transfer-accept');

  @override
  ConsumerState<TransferAcceptPage> createState() => _TransferAcceptPageState();
}

class _TransferAcceptPageState extends ConsumerState<TransferAcceptPage> {
  TransferOffer? _offer;
  Object? _loadError;
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _answers = QuestionAnswers();
  final _formKey = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;
  TransferAccepted? _done;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _answers.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.token.isEmpty) {
      setState(() => _offer = const TransferOffer(status: 'invalid', acceptable: false, reason: 'invalid'));
      return;
    }
    try {
      final o = await ref.read(ticketTransferRepositoryProvider).offer(widget.token);
      _answers.setQuestions(o.questions);
      _name.text = o.toName ?? '';
      if (mounted) setState(() => _offer = o);
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    }
  }

  Future<void> _accept({bool asGuest = false}) async {
    final o = _offer!;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter your name as it should be on the ticket.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final shown = _answers.shownKeys;
      final answers = {
        for (final e in _answers.collect().entries)
          if (shown.contains(e.key)) e.key: e.value,
      };
      final done = await ref.read(ticketTransferRepositoryProvider).accept(widget.token,
          fullName: _name.text,
          phone: _phone.text,
          answers: o.answersRequired ? answers : null,
          asGuest: asGuest || (o.signedInMatches == false));
      if (mounted) setState(() => _done = done);
    } on TicketTransferRefused catch (e) {
      if (mounted) setState(() => _error = e.message ?? ticketTransferRefusal(e.reason));
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t take the ticket. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        final o = _offer;
        Widget body;
        if (_done != null) {
          final code = _done!.ticketId;
          body = MoaResultScaffold(
            top: 32,
            body: [
              Center(
                child: Container(
                  width: 88,
                  height: 88,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
                  child: MoaIcon(MoaIcons.check, size: 40, color: c.onAccent),
                ),
              ),
              Text('The ticket is yours', textAlign: TextAlign.center, style: MoaType.displayL.copyWith(color: c.ink)),
              Text(
                'You’re in for ${o?.eventName ?? 'the event'}. We’ve emailed your ticket too.',
                textAlign: TextAlign.center,
                style: MoaType.fieldValue.copyWith(color: c.muted, height: 23 / 15),
              ),
            ],
            foot: MoaStickyActions(
              primaryLabel: code == null ? 'Done' : 'View ticket',
              onPrimary: () => code == null
                  ? Navigator.of(context).maybePop()
                  : GoRouter.of(context).go('/tickets/${Uri.encodeComponent(code)}'),
            ),
          );
        } else if (o == null) {
          body = Center(
            child: _loadError == null
                ? const AppSpinner()
                : Padding(
                    padding: const EdgeInsets.all(MoaSpace.s16),
                    child: Text('Couldn’t open this transfer. Try again later.',
                        textAlign: TextAlign.center, style: MoaType.bodyRelaxed.copyWith(color: c.text)),
                  ),
          );
        } else {
          final when = o.startsAt == null ? null : DateFormat('EEE d MMM, h:mm a').format(o.startsAt!);
          final signedIn = ref.watch(isAuthenticatedProvider);
          final otherAccount = o.signedInMatches == false;
          body = Column(children: [
            MoaAppBar(title: 'Ticket transfer', inline: true, onBack: () => Navigator.of(context).maybePop()),
            Expanded(
              child: Form(
                key: _formKey,
                child: ListenableBuilder(
                  listenable: _answers,
                  builder: (context, _) => ListView(
                    padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s16, MoaSpace.s16, MoaSpace.s24),
                    children: [
                      Text(
                        '${o.fromName ?? 'Someone'} sent you a ticket',
                        style: MoaType.displayL.copyWith(color: c.ink),
                      ),
                      const SizedBox(height: MoaSpace.s12),
                      MoaOutlinedCard(children: [
                        Text(o.eventName ?? 'An event', style: MoaType.labelStrong.copyWith(color: c.ink)),
                        if (when != null) MoaKeyValueRow('When', when),
                        if (o.ticketType != null) MoaKeyValueRow('Ticket', o.ticketType!),
                        if (o.expiresAt != null) MoaKeyValueRow('Accept by', _when(o.expiresAt!)),
                      ]),
                      const SizedBox(height: MoaSpace.s16),
                      if (!o.acceptable)
                        MoaInfoNote(ticketTransferRefusal(o.reason ?? o.status))
                      else ...[
                        if (otherAccount)
                          MoaInfoNote(
                              'This ticket was sent to ${o.toEmail ?? 'another address'}, and you’re signed in as ${o.signedInEmail}. You can take it as a guest.')
                        else if (!signedIn)
                          MoaInfoNote(
                              'Sign in with ${o.toEmail ?? 'the address it was sent to'} to keep it in your account, or take it as a guest.'),
                        const SizedBox(height: MoaSpace.s16),
                        MoaTextField(label: 'Your name', controller: _name),
                        const SizedBox(height: MoaSpace.s12),
                        MoaTextField(
                            label: 'Phone', optional: true, controller: _phone, keyboardType: TextInputType.phone),
                        if (o.answersRequired)
                          for (final q in o.questions)
                            if (_answers.shownKeys.contains(q.key)) ...[
                              const SizedBox(height: MoaSpace.s12),
                              QuestionField(detail: q, answers: _answers, moa: true),
                            ],
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: MoaSpace.s12),
                        Text(_error!, style: MoaType.small.copyWith(color: c.textError)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (o.acceptable)
              MoaStickyActions(
                primaryKey: TransferAcceptPage.acceptKey,
                primaryLabel: _busy ? 'Taking it…' : (signedIn && !otherAccount ? 'Accept ticket' : 'Take it as a guest'),
                onPrimary: _busy ? null : () => _accept(asGuest: !signedIn || otherAccount),
                secondaryLabel: !signedIn ? 'Sign in first' : null,
                onSecondary: !signedIn
                    ? () => context.push(signInLocation('/tickets/transfer?t=${Uri.encodeQueryComponent(widget.token)}'))
                    : null,
              ),
          ]);
        }
        return Scaffold(backgroundColor: c.bg, body: SafeArea(bottom: false, child: body));
      }),
    );
  }
}
