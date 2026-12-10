import 'package:finnet/core/utils/json_read.dart';

/// A ticket's open transfer offer (backend batch 14 `transfer.pending`).
class PendingTransfer {
  const PendingTransfer({required this.id, this.status, this.toEmail, this.toEmailMasked, this.toName, this.createdAt, this.expiresAt});

  final String id;
  final String? status;
  final String? toEmail;
  final String? toEmailMasked;
  final String? toName;
  final DateTime? createdAt;
  final DateTime? expiresAt;

  /// The address as the app shows it: the holder's own typed address when
  /// sent, else the masked one.
  String get to => toEmail ?? toEmailMasked ?? 'them';

  static PendingTransfer? fromJson(Object? json) {
    final o = jsonObject(json);
    if (o == null) return null;
    return PendingTransfer(
      id: jsonString(o['id']) ?? '${o['id'] ?? ''}',
      status: jsonString(o['status']),
      toEmail: jsonString(o['to_email']),
      toEmailMasked: jsonString(o['to_email_masked']),
      toName: jsonString(o['to_name']),
      createdAt: jsonDate(o['created_at'])?.toLocal(),
      expiresAt: jsonDate(o['expires_at'])?.toLocal(),
    );
  }
}

/// What the ticket's holder may do about passing it on (batch 14
/// `transfer` on `GET /events/tickets/{code}` and
/// `GET /tickets/transfer/mine/{code}`). Once only, by email; the club can
/// switch it off; the cutoff is final; speaker and staff tickets can't move.
class TicketTransferState {
  const TicketTransferState({
    required this.canTransfer,
    this.refusal,
    this.enabled = true,
    this.cutoffAt,
    this.pending,
    this.transferredAt,
    this.receivedByTransfer = false,
  });

  final bool canTransfer;

  /// cancelled, already_transferred, checked_in, started, not_allowed,
  /// cutoff, role, pending_payment, transfer_pending.
  final String? refusal;
  final bool enabled;
  final DateTime? cutoffAt;
  final PendingTransfer? pending;
  final DateTime? transferredAt;
  final bool receivedByTransfer;

  /// "Transfer" belongs in the ⋮ menu: it can move, or an offer is open
  /// (to see or withdraw it), or the club allows it but a rule says no now.
  bool get showInMenu => canTransfer || pending != null || (enabled && refusal != null && refusal != 'role');

  static TicketTransferState? fromJson(Object? json) {
    final o = jsonObject(json);
    if (o == null) return null;
    return TicketTransferState(
      canTransfer: jsonBool(o['can_transfer']) ?? false,
      refusal: jsonString(o['refusal']),
      enabled: jsonBool(o['enabled']) ?? true,
      cutoffAt: jsonDate(o['cutoff_at'])?.toLocal(),
      pending: PendingTransfer.fromJson(o['pending']),
      transferredAt: jsonDate(o['transferred_at'])?.toLocal(),
      receivedByTransfer: jsonBool(o['received_by_transfer']) ?? false,
    );
  }
}

/// Why a ticket can't be passed on, in the app's words.
String ticketTransferRefusal(String? reason) => switch ((reason ?? '').toLowerCase()) {
      'cancelled' => 'This ticket was given back or removed, so it can’t be transferred.',
      'already_transferred' => 'This ticket was transferred once already. A ticket can move only once.',
      'checked_in' => 'This ticket was used at the door already.',
      'started' => 'The event has started, so the ticket can’t move now.',
      'not_allowed' => 'The organiser doesn’t allow ticket transfers for this event.',
      'cutoff' => 'Transfers for this event have closed.',
      'role' => 'Speaker and team tickets can’t be transferred.',
      'pending_payment' => 'Finish paying for this ticket before you transfer it.',
      'transfer_pending' => 'This ticket is already on its way to someone else.',
      'same_holder' => 'That’s your own address. Enter the email of the person taking your place.',
      'club_email' => 'That address belongs to a club account. Use the person’s own email.',
      'recipient_registered' => 'They already have a ticket for this event.',
      'too_many_transfers' => 'Too many tries on this ticket. Ask the organiser for help.',
      'signed_in_as_other' => 'This transfer was sent to a different email address than the one you’re signed in with.',
      'transfer_cancelled' => 'The sender withdrew this transfer.',
      'transfer_expired' => 'This transfer has expired. Ask the sender to send it again.',
      _ => 'This ticket can’t be transferred right now.',
    };
