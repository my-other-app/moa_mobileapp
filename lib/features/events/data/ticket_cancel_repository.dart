import 'package:dio/dio.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What comes back for a paid ticket given back: the amount paid, the
/// gateway's fee kept, and the refund (rupees).
class TicketRefundQuote {
  const TicketRefundQuote({required this.paid, required this.fee, required this.refund, this.note});

  final double paid;
  final double fee;
  final double refund;

  /// The server's "gateway fee kept" line (batch 10 `refund.note`).
  final String? note;

  static TicketRefundQuote? fromJson(Object? json) {
    final o = jsonObject(json);
    final refund = jsonDouble(o?['refund']);
    if (o == null || refund == null) return null;
    return TicketRefundQuote(
      paid: jsonDouble(o['paid']) ?? refund,
      fee: jsonDouble(o['fee']) ?? 0,
      refund: refund,
      note: jsonString(o['note']),
    );
  }
}

/// `GET /tickets/cancel/{token}` (batch 4 item 4): whether the ticket can be
/// given back, and for a paid one what comes back and until when.
class TicketCancelPreview {
  const TicketCancelPreview({
    required this.cancellable,
    this.reason,
    this.eventId,
    this.eventName,
    this.eventSlug,
    this.startsAt,
    this.poster,
    this.attendeeName,
    this.maskedCode,
    this.refund,
    this.paidCancelUntil,
    this.organiserEmail,
    this.cancelDeadline,
  });

  final bool cancellable;

  /// Why not: paid, started, checked_in, already_cancelled, not_allowed,
  /// invalid, deadline, transferred_paid (batch 14).
  final String? reason;
  final int? eventId;
  final String? eventName;
  final String? eventSlug;
  final DateTime? startsAt;
  final String? poster;
  final String? attendeeName;
  final String? maskedCode;
  final TicketRefundQuote? refund;
  final DateTime? paidCancelUntil;
  final String? organiserEmail;

  /// The last moment to give it back (batch 10 `cancel_deadline`: the paid
  /// deadline, else the event's start).
  final DateTime? cancelDeadline;

  bool get paid => refund != null;

  static TicketCancelPreview fromJson(Object? json) {
    final o = jsonObject(json) ?? const {};
    final event = jsonObject(o['event']);
    return TicketCancelPreview(
      cancellable: jsonBool(o['cancellable']) ?? false,
      reason: jsonString(o['reason']),
      eventId: jsonInt(event?['id']),
      eventName: jsonString(event?['name']),
      eventSlug: jsonString(event?['slug']),
      startsAt: jsonDate(event?['starts_at'])?.toLocal(),
      poster: jsonString(event?['poster']),
      attendeeName: jsonString(o['attendee_name']),
      maskedCode: jsonString(o['ticket_code_masked']),
      refund: TicketRefundQuote.fromJson(o['refund']),
      paidCancelUntil: jsonDate(o['paid_cancel_until'])?.toLocal(),
      organiserEmail: jsonString(o['organiser_email']),
      cancelDeadline: jsonDate(o['cancel_deadline'])?.toLocal(),
    );
  }
}

/// The ticket was given back; [refund] for a paid one.
class TicketCancelResult {
  const TicketCancelResult({this.refund});
  final TicketRefundQuote? refund;
}

/// The server would not take the ticket back: [reason] is one of
/// [TicketCancelPreview.reason]'s codes, or `refund_failed` when Razorpay
/// refused the refund (502 REFUND_FAILED; the ticket stays).
class TicketCancelRefused implements Exception {
  const TicketCancelRefused(this.reason, [this.message]);
  final String reason;
  final String? message;

  static const refundFailed = 'refund_failed';
}

/// Which ticket to give back: by the email link's token
/// (`/tickets/cancel/{token}`, public) or, signed in, by the ticket's own
/// code (`/tickets/cancel/mine/{code}`, batch 10; the owner only).
class TicketCancelRef {
  const TicketCancelRef.token(String token)
      : value = token,
        mine = false;
  const TicketCancelRef.mine(String code)
      : value = code,
        mine = true;

  final String value;
  final bool mine;

  String get path => mine
      ? '/tickets/cancel/mine/${Uri.encodeComponent(value)}'
      : '/tickets/cancel/${Uri.encodeComponent(value)}';
}

/// "Give my ticket back": the email link's token route, or the signed-in
/// owner's route by ticket code ([TicketCancelRef]).
class TicketCancelRepository {
  TicketCancelRepository(this._dio);

  final Dio _dio;

  static const reasonMax = 300;

  /// [token] is a [TicketCancelRef] or the email link's token.
  Future<TicketCancelPreview> preview(Object token) async {
    final res = await _dio.get<dynamic>(_ref(token).path);
    return TicketCancelPreview.fromJson(res.data);
  }

  static TicketCancelRef _ref(Object t) => t is TicketCancelRef ? t : TicketCancelRef.token('$t');

  Future<TicketCancelResult> cancel(Object token, {String? reason}) async {
    final note = reason?.trim() ?? '';
    try {
      final res = await _dio.post<dynamic>(_ref(token).path,
          data: {if (note.isNotEmpty) 'reason': note.length > reasonMax ? note.substring(0, reasonMax) : note});
      return TicketCancelResult(refund: TicketRefundQuote.fromJson(jsonObject(res.data)?['refund']));
    } catch (e) {
      final status = statusCodeOf(e);
      if (status == 502 && errorCodeOf(e) == 'REFUND_FAILED') {
        throw const TicketCancelRefused(TicketCancelRefused.refundFailed);
      }
      if (status == 409) {
        throw TicketCancelRefused((errorCodeOf(e) ?? 'not_allowed').toLowerCase());
      }
      rethrow;
    }
  }
}

final ticketCancelRepositoryProvider =
    Provider<TicketCancelRepository>((ref) => TicketCancelRepository(ref.watch(dioProvider)));
