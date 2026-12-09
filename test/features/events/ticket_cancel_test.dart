import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finnet/core/network/interceptors/error_interceptor.dart';
import 'package:finnet/features/events/data/ticket_cancel_repository.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_cancel_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers by method: GET the preview, POST the cancel.
class _Server implements HttpClientAdapter {
  _Server({required this.preview, this.postStatus = 200, this.postBody});

  final Object preview;
  final int postStatus;
  final Object? postBody;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    final post = options.method == 'POST';
    return ResponseBody.fromString(jsonEncode(post ? postBody ?? {'cancelled': true} : preview), post ? postStatus : 200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
  }

  @override
  void close({bool force = false}) {}
}

TicketCancelRepository _repo(_Server s) => TicketCancelRepository(Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
  ..httpClientAdapter = s
  ..interceptors.add(ErrorInterceptor()));

const _paid = {
  'event': {'id': 7, 'name': 'Hack Night', 'slug': 'hack-night', 'starts_at': '2030-12-20T03:30:00Z'},
  'attendee_name': 'Nikhil',
  'ticket_code_masked': 'MOA-••••-2291',
  'cancellable': true,
  'reason': null,
  'refund': {'paid': 500.0, 'fee': 11.8, 'refund': 488.2},
  'paid_cancel_until': '2030-12-18T03:30:00Z',
};

void main() {
  test('the preview reads the refund and the deadline', () async {
    final p = await _repo(_Server(preview: _paid)).preview('tok.sig');
    expect(p.cancellable, isTrue);
    expect(p.paid, isTrue);
    expect(p.refund!.refund, 488.2);
    expect(p.refund!.fee, 11.8);
    expect(p.paidCancelUntil, DateTime.utc(2030, 12, 18, 3, 30).toLocal());
    expect(p.eventName, 'Hack Night');
  });

  test('cancel posts the reason; a 409 names why, a 502 REFUND_FAILED keeps the ticket', () async {
    final ok = _Server(preview: _paid, postBody: {'cancelled': true, 'refund': {'paid': 500, 'fee': 11.8, 'refund': 488.2}});
    final r = await _repo(ok).cancel('tok.sig', reason: '  Exams  ');
    expect(r.refund!.refund, 488.2);
    expect(ok.requests.single.path, '/tickets/cancel/tok.sig');
    expect(ok.requests.single.data, {'reason': 'Exams'});

    final late = _Server(preview: _paid, postStatus: 409, postBody: {'message': 'x', 'error_code': 'deadline'});
    await expectLater(_repo(late).cancel('t'), throwsA(isA<TicketCancelRefused>().having((e) => e.reason, 'reason', 'deadline')));

    final refused = _Server(preview: _paid, postStatus: 502, postBody: {'message': 'x', 'error_code': 'REFUND_FAILED'});
    await expectLater(_repo(refused).cancel('t'),
        throwsA(isA<TicketCancelRefused>().having((e) => e.reason, 'reason', TicketCancelRefused.refundFailed)));
  });

  testWidgets('the link opens T6 with the refund; Cancel my ticket shows T7', (tester) async {
    tester.view.physicalSize = const Size(393, 852);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = _Server(preview: _paid, postBody: {'cancelled': true, 'refund': {'paid': 500, 'fee': 11.8, 'refund': 488.2}});
    await tester.pumpWidget(ProviderScope(
      overrides: [ticketCancelRepositoryProvider.overrideWithValue(_repo(s))],
      child: const MaterialApp(home: TicketCancelLinkPage(token: 'tok.sig')),
    ));
    await tester.pumpAndSettle();
    expect(find.text('₹488.20'), findsOneWidget);
    expect(find.text('₹11.80'), findsOneWidget);
    expect(find.textContaining('Refundable until'), findsOneWidget);

    await tester.tap(find.byKey(TicketCancelSheetView.confirmKey));
    await tester.pumpAndSettle();
    expect(find.text('Ticket cancelled'), findsOneWidget);
    expect(s.requests.where((r) => r.method == 'POST'), hasLength(1));
  });

  testWidgets('a ticket that cannot be given back says why, with no cancel button', (tester) async {
    final s = _Server(preview: {..._paid, 'cancellable': false, 'reason': 'deadline', 'refund': null});
    await tester.pumpWidget(ProviderScope(
      overrides: [ticketCancelRepositoryProvider.overrideWithValue(_repo(s))],
      child: const MaterialApp(home: TicketCancelLinkPage(token: 'tok.sig')),
    ));
    await tester.pumpAndSettle();
    expect(find.text(ticketCancelRefusal('deadline')), findsOneWidget);
    expect(find.byKey(TicketCancelSheetView.confirmKey), findsNothing);
  });
}
