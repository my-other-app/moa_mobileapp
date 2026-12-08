import 'package:finnet/features/home/presentation/redesign/for_you_feed_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the next event line reads like Figma H1', () {
    final now = DateTime(2026, 12, 17, 10);
    expect(nextEventWhen(DateTime(2026, 12, 20, 9), now), 'Sun 20 Dec · 09:00 · in 3 days');
    expect(nextEventWhen(DateTime(2026, 12, 18, 9), now), 'Fri 18 Dec · 09:00 · tomorrow');
    expect(nextEventWhen(DateTime(2026, 12, 17, 18), now), 'Thu 17 Dec · 18:00 · today');
    expect(nextEventWhen(null, now), '');
  });
}
