// Figma E3: the event page's "Choose a ticket" sheet.
import 'package:finnet/features/events/domain/event_page_rules.dart';
import 'package:finnet/features/events/domain/ticketing.dart';
import 'package:finnet/features/events/presentation/redesign/choose_ticket_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _types = [
  TicketType(id: 1, name: 'Student pass', description: 'College ID at the door', price: 499, status: TicketTypeStatus.soldOut, waitlist: true),
  TicketType(id: 2, name: 'Professional', price: 999, available: 3),
  TicketType(id: 3, name: 'Team of 4', price: 1799),
];

void main() {
  test('a row says its price and where it stands', () {
    final sold = TicketChoice.of(_types[0]);
    expect(sold.price, '₹499');
    expect(sold.body, 'College ID at the door · Sold out · waiting list open');
    expect(sold.enabled, isFalse);
    expect(TicketChoice.of(_types[1]).body, 'Only 3 left');
    expect(TicketChoice.of(_types[2]).price, '₹1,799');
  });

  test('the paid self-cancel note', () {
    final start = DateTime(2026, 12, 12, 9);
    expect(paidCancelNote(null, start), isNull);
    expect(paidCancelNote(start.subtract(const Duration(hours: 48)), start),
        'Refundable until 48 hours before the event (gateway fee kept).');
  });

  testWidgets('starts on the first type on sale; Continue hands it back', (tester) async {
    TicketType? picked;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => picked = await showChooseTicketSheet(context, types: _types, subtitle: 'Hack · Sat 12 Dec'),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('1 × Professional'), findsOneWidget);
    // Sold out: not choosable.
    await tester.tap(find.byKey(const ValueKey('ticket-choice-1')));
    await tester.pump();
    expect(find.text('1 × Professional'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ticket-choice-3')));
    await tester.pump();
    expect(find.text('1 × Team of 4'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ticket-choice-continue')));
    await tester.pumpAndSettle();
    expect(picked?.id, 3);
  });
}
