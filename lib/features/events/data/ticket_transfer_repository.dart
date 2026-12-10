import 'dart:math';

import 'package:dio/dio.dart';
import 'package:finnet/common/models/events/event_model.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/events/domain/ticket_transfer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The server said no; [reason] is its code in lower case (batch 14:
/// cancelled, already_transferred, cutoff, role, same_holder,
/// recipient_registered, too_many_transfers, signed_in_as_other,
/// transfer_cancelled, transfer_expired, ...). [message] is its own words.
class TicketTransferRefused implements Exception {
  const TicketTransferRefused(this.reason, [this.message]);
  final String reason;
  final String? message;

  @override
  String toString() => 'TicketTransferRefused($reason)';
}

/// What a transfer link offers (`GET /tickets/transfer/accept/{token}`).
class TransferOffer {
  const TransferOffer({
    required this.status,
    required this.acceptable,
    this.reason,
    this.eventId,
    this.eventName,
    this.eventSlug,
    this.startsAt,
    this.poster,
    this.fromName,
    this.toEmail,
    this.toName,
    this.ticketType,
    this.expiresAt,
    this.questions = const [],
    this.answersRequired = false,
    this.signedInEmail,
    this.signedInMatches,
  });

  /// pending, accepted, cancelled, expired, invalid.
  final String status;
  final bool acceptable;
  final String? reason;
  final int? eventId;
  final String? eventName;
  final String? eventSlug;
  final DateTime? startsAt;
  final String? poster;
  final String? fromName;
  final String? toEmail;
  final String? toName;
  final String? ticketType;
  final DateTime? expiresAt;
  final List<AdditionalDetail> questions;
  final bool answersRequired;

  /// The app's own account, when signed in (`signed_in_as`).
  final String? signedInEmail;
  final bool? signedInMatches;

  static TransferOffer fromJson(Object? json) {
    final o = jsonObject(json) ?? const {};
    final event = jsonObject(o['event']);
    final me = jsonObject(o['signed_in_as']);
    return TransferOffer(
      status: jsonString(o['status']) ?? 'invalid',
      acceptable: jsonBool(o['acceptable']) ?? false,
      reason: jsonString(o['reason']),
      eventId: jsonInt(event?['id']),
      eventName: jsonString(event?['name']),
      eventSlug: jsonString(event?['slug']),
      startsAt: jsonDate(event?['starts_at'])?.toLocal(),
      poster: jsonString(event?['poster']),
      fromName: jsonString(o['from_name']),
      toEmail: jsonString(o['to_email']),
      toName: jsonString(o['to_name']),
      ticketType: jsonString(o['ticket_type']),
      expiresAt: jsonDate(o['expires_at'])?.toLocal(),
      questions: [
        for (final q in jsonObjects(o['questions']))
          if (_question(q) case final d?) d,
      ],
      answersRequired: jsonBool(o['answers_required']) ?? false,
      signedInEmail: jsonString(me?['email']),
      signedInMatches: jsonBool(me?['matches']),
    );
  }

  static AdditionalDetail? _question(Map<String, dynamic> q) {
    try {
      return AdditionalDetail.fromJson(q);
    } catch (_) {
      return null;
    }
  }
}

/// The accepted ticket: its fresh code, and a guest's session when taken as
/// a guest.
class TransferAccepted {
  const TransferAccepted({this.ticketId, this.eventId, this.authToken});
  final String? ticketId;
  final int? eventId;
  final String? authToken;
}

/// Ticket transfer (backend batch 14): the holder offers the ticket once, by
/// email; the person it is offered to accepts it through the emailed link
/// (`/tickets/transfer?t=`). Older servers answer 404: callers hide the
/// feature then.
class TicketTransferRepository {
  TicketTransferRepository(this._dio);

  final Dio _dio;

  static String _mine(String code) => '/tickets/transfer/mine/${Uri.encodeComponent(code)}';

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (e) {
      final status = statusCodeOf(e);
      if (status == 409 || status == 422 || status == 429) {
        final api = apiExceptionOf(e);
        throw TicketTransferRefused((errorCodeOf(e) ?? 'not_allowed').toLowerCase(), api?.userMessage);
      }
      rethrow;
    }
  }

  /// The signed-in holder's state for [code]; null when the server has no
  /// transfers (404/405).
  Future<TicketTransferState?> state(String code) async {
    try {
      final res = await _dio.get<dynamic>(_mine(code));
      return TicketTransferState.fromJson(res.data);
    } catch (e) {
      final status = statusCodeOf(e);
      if (status == 404 || status == 405) return null;
      rethrow;
    }
  }

  /// Offers the ticket to [email]. Repeating it to the same address returns
  /// the same offer (the server is idempotent on address and [clientRef]).
  Future<PendingTransfer?> start(String code, {required String email, String? name, String? clientRef}) =>
      _guard(() async {
        final res = await _dio.post<dynamic>(_mine(code), data: {
          'to_email': email.trim(),
          if ((name ?? '').trim().isNotEmpty) 'to_name': name!.trim(),
          'client_ref': clientRef ?? newClientRef(),
        });
        return PendingTransfer.fromJson(jsonObject(res.data)?['transfer']);
      });

  /// Takes back the open offer.
  Future<void> withdraw(String code) => _guard(() => _dio.delete<dynamic>(_mine(code)));

  Future<TransferOffer> offer(String token) async {
    final res = await _dio.get<dynamic>('/tickets/transfer/accept/${Uri.encodeComponent(token)}');
    return TransferOffer.fromJson(res.data);
  }

  Future<TransferAccepted> accept(String token,
          {required String fullName, String? phone, Map<String, Object?>? answers, bool asGuest = false}) =>
      _guard(() async {
        final res = await _dio.post<dynamic>('/tickets/transfer/accept/${Uri.encodeComponent(token)}', data: {
          'full_name': fullName.trim(),
          if ((phone ?? '').trim().isNotEmpty) 'phone': phone!.trim(),
          if (answers != null && answers.isNotEmpty) 'additional_details': answers,
          if (asGuest) 'as_guest': true,
        });
        final o = jsonObject(res.data) ?? const {};
        return TransferAccepted(
          ticketId: jsonString(o['ticket_id']),
          eventId: jsonInt(o['event_id']),
          authToken: jsonString(o['auth_token']),
        );
      });

  /// 16 random hex characters: one offer per tap, even if the tap repeats.
  static String newClientRef() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}

final ticketTransferRepositoryProvider =
    Provider<TicketTransferRepository>((ref) => TicketTransferRepository(ref.watch(dioProvider)));
