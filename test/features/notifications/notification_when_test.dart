import 'package:finnet/features/profile/presentation/pages/notifications/notifications_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 11, 10, 15); // a Friday
  test('today: minutes, then hours', () {
    expect(notificationWhen(now.subtract(const Duration(minutes: 5)), now), '5 min ago');
    expect(notificationWhen(now.subtract(const Duration(hours: 3)), now), '3 h ago');
  });
  test('this week: the weekday; older: the date', () {
    expect(notificationWhen(DateTime(2026, 12, 7, 9), now), 'Mon');
    expect(notificationWhen(DateTime(2026, 11, 12, 9), now), '12 Nov');
  });
}
