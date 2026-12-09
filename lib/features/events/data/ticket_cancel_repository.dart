import 'package:dio/dio.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What comes back for a paid ticket given back: the amount paid, the
/// gateway's fee kept, and the refund (rupees).
class TicketRefundQuote {
  const TicketRefundQuote({required this.paid, required this.fee, required this.refund});

  final double paid;
  final double fee;
  final double refund;

  static TicketRefundQuote? fromJson(Object? json) {
    final o = jsonObject(json);
    final refund = jsonDouble(o?['refund']);
    if (o == null || refund == null) return null;
    return TicketRefundQuote(
      paid: jsonDouble(o['paid']) ?? refund,
      fee: jsonDouble(o['fee']) ?? 0,
      refund: refund,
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
  });

  final bool cancellable;

  /// Why not: paid, started, checked_in, already_cancelled, not_allowed,
  /// invalid, deadline.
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

/// The guest's "Give my ticket back" (`GET/POST /tickets/cancel/{token}`,
/// public, by the token in the ticket email's link).
class TicketCancelRepository {
  TicketCancelRepository(this._dio);

  final Dio _dio;

  static const reasonMax = 300;

  Future<TicketCancelPreview> preview(String token) async {
    final res = await _dio.get<dynamic>('/tickets/cancel/${Uri.encodeComponent(token)}');
    return TicketCancelPreview.fromJson(res.data);
  }

  Future<TicketCancelResult> cancel(String token, {String? reason}) async {
    final note = reason?.trim() ?? '';
    try {
      final res = await _dio.post<dynamic>('/tickets/cancel/${Uri.encodeComponent(token)}',
          data: {if (note.isNotEmpty) 'reason': note.length > reasonMax ? note.substring(0, reasonMax) : note});
      return TicketCancelResult(refund: TicketRefundQuote.fromJson(jsonObject(res.data)?['refund']));
    } catch (e) {
      final status = statusCodeOf(e);
      if (status == 502 && errorCodeOf(e) == 'REFUND_FAILED') {
        throw const TicketCancelRefused(TicketCancelRefused.refundFailed);
      }
      if (status == 409) {
        throw TicketCancelRefused(errorCodeOf(e) ?? 'not_allowed');
      }
      rethrow;
    }
  }
}

final ticketCancelRepositoryProvider =
    Provider<TicketCancelRepository>((ref) => TicketCancelRepository(ref.watch(dioProvider)));
