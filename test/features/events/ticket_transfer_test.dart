import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finnet/core/network/interceptors/error_interceptor.dart';
import 'package:finnet/features/events/data/ticket_transfer_repository.dart';
import 'package:finnet/features/events/domain/online_join.dart';
import 'package:finnet/features/events/domain/ticket_transfer.dart';
import 'package:finnet/features/events/presentation/providers/ticket_details_provider.dart';
import 'package:finnet/features/events/presentation/redesign/online_join_card.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_transfer_view.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Server implements HttpClientAdapter {
  _Server(this.answer);
  final (int, Object) Function(RequestOptions) answer;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async {
    requests.add(o);
    final (status, body) = answer(o);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

TicketTransferRepository _repo(_Server s) => TicketTransferRepository(
    Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
      ..httpClientAdapter = s
      ..interceptors.add(ErrorInterceptor()));

const _state = {
  'can_transfer': true,
  'refusal': null,
  'enabled': true,
  'cutoff_at': '2030-12-19T03:30:00Z',
  'pending': null,
  'transferred_at': null,
  'received_by_transfer': false,
};

void main() {
  test('the ticket payload reads cancel, transfer, check-in and the join link (batches 10, 14, 17)', () {
    final d = TicketDetails.of({
      'can_cancel': false,
      'cancel_refusal': 'transferred_paid',
      'checked_in': true,
      'transfer': {..._state, 'can_transfer': false, 'refusal': 'already_transferred'},
      'online_join': {'online': true, 'platform': 'Google Meet', 'status': 'open', 'join_url': 'https://meet.google.com/x'},
    })!;
    expect(d.canCancel, isFalse);
    expect(d.cancelRefusal, 'transferred_paid');
    expect(d.checkedIn, isTrue);
    expect(d.transfer!.refusal, 'already_transferred');
    expect(d.onlineJoin!.isOpen, isTrue);
    // An older server: nothing new, nothing shown.
    final old = TicketDetails.of({'ticket_revoked': false})!;
    expect(old.canCancel, isNull);
    expect(old.transfer, isNull);
    expect(old.onlineJoin, isNull);
  });

  test('join card words follow the status', () {
    expect(onlineJoinLine(const OnlineJoin(online: false)), isNull);
    expect(onlineJoinLine(OnlineJoin(online: true, status: 'not_yet', opensAt: DateTime(2030, 1, 1, 9, 45))),
        contains('9:45 AM'));
    expect(onlineJoinLine(const OnlineJoin(online: true, status: 'no_link')), contains('hasn’t added'));
  });

  test('start, state and withdraw on /tickets/transfer/mine/{code}; a refusal names its reason', () async {
    final s = _Server((o) => switch (o.method) {
          'POST' => (201, {'transfer': {'id': 't1', 'status': 'pending', 'to_email': 'a@b.in'}, 'created': true}),
          'DELETE' => (200, {'cancelled': true}),
          _ => (200, _state),
        });
    final repo = _repo(s);
    final st = await repo.state('MOA-1');
    expect(st!.canTransfer, isTrue);
    final p = await repo.start('MOA-1', email: ' a@b.in ', name: 'Asha', clientRef: 'abcdefgh12345678');
    expect(p!.toEmail, 'a@b.in');
    expect(s.requests[1].path, '/tickets/transfer/mine/MOA-1');
    expect(s.requests[1].data, {'to_email': 'a@b.in', 'to_name': 'Asha', 'client_ref': 'abcdefgh12345678'});
    await repo.withdraw('MOA-1');
    expect(s.requests.last.method, 'DELETE');

    final refused = _repo(_Server((o) => (409, {'message': 'x', 'error_code': 'CUTOFF', 'errors': {'reason': 'cutoff'}})));
    await expectLater(refused.start('MOA-1', email: 'a@b.in'),
        throwsA(isA<TicketTransferRefused>().having((e) => e.reason, 'reason', 'cutoff')));
    // An older server has no transfers: null, so the menu hides it.
    expect(await _repo(_Server((o) => (404, {'message': 'nope'}))).state('MOA-1'), isNull);
  });

  test('accept sends the name, the answers and as_guest', () async {
    final s = _Server((o) => o.method == 'POST'
        ? (200, {'accepted': true, 'ticket_id': 'MOA-NEW', 'registration_id': 'r', 'event_id': 7})
        : (200, {'status': 'pending', 'acceptable': true, 'event': {'id': 7, 'name': 'Hack'}, 'from_name': 'Nikhil'}));
    final repo = _repo(s);
    final offer = await repo.offer('tok.sig');
    expect(offer.acceptable, isTrue);
    expect(offer.fromName, 'Nikhil');
    final done = await repo.accept('tok.sig', fullName: 'Asha', answers: {'q1': 'x'}, asGuest: true);
    expect(done.ticketId, 'MOA-NEW');
    expect(s.requests.last.data, {'full_name': 'Asha', 'additional_details': {'q1': 'x'}, 'as_guest': true});
  });

  testWidgets('the sheet: the form when it can move, the open offer with Withdraw, else why not', (tester) async {
    Widget sheet(TicketTransferState st) => MaterialApp(
          theme: MoaTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: TicketTransferSheetView(
                subtitle: 'Hack · Sat 19 Dec',
                state: st,
                email: TextEditingController(),
                name: TextEditingController(),
                busy: false,
                onSend: () {},
                onWithdraw: () {},
                onClose: () {},
              ),
            ),
          ),
        );
    await tester.pumpWidget(sheet(TicketTransferState.fromJson(_state)!));
    expect(find.byKey(TicketTransferSheetView.sendKey), findsOneWidget);
    await tester.pumpWidget(sheet(TicketTransferState.fromJson({
      ..._state,
      'can_transfer': false,
      'refusal': 'transfer_pending',
      'pending': {'id': 't1', 'to_email': 'a@b.in', 'expires_at': '2030-12-18T03:30:00Z'},
    })!));
    expect(find.byKey(TicketTransferSheetView.withdrawKey), findsOneWidget);
    expect(find.text('Sent to a@b.in'), findsOneWidget);
    await tester.pumpWidget(sheet(TicketTransferState.fromJson({..._state, 'can_transfer': false, 'refusal': 'role'})!));
    expect(find.text(ticketTransferRefusal('role')), findsOneWidget);
    expect(find.byKey(TicketTransferSheetView.sendKey), findsNothing);
  });
}
