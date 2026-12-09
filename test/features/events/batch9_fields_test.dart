import 'package:finnet/features/events/domain/event_recap.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_rows.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Tickets rows (batch 9 item 9)', () {
    test('the amount paid, else the ticket name, else Free / Paid', () {
      expect(ticketRowPrice({'paid_amount': 199.0, 'ticket_type_name': 'Student pass', 'has_fee': true}), '₹199 paid');
      expect(ticketRowPrice({'paid_amount': 1499.5, 'has_fee': true}), '₹1,499.50 paid');
      expect(ticketRowPrice({'paid_amount': 0, 'ticket_type_name': 'Student pass', 'has_fee': true}), 'Student pass');
      expect(ticketRowPrice({'has_fee': false}), 'Free');
      expect(ticketRowPrice({'has_fee': true, 'is_paid': true}), 'Paid');
    });
  });

  test('recap.projects is read when sent and null otherwise (batch 9 item 10)', () {
    expect(EventRecap.fromJson({'projects': 38})!.projects, 38);
    expect(EventRecap.fromJson({'show_ups': 4})!.projects, isNull);
  });
}
