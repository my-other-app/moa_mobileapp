import 'package:finnet/common/models/events/agenda_model.dart';
import 'package:finnet/features/events/presentation/providers/event_day_provider.dart';
import 'package:finnet/features/home/presentation/redesign/for_you_feed_page.dart';
import 'package:flutter_test/flutter_test.dart';

AgendaItem _item(String id, int h, int m, {int mins = 60}) => AgendaItem.fromJson({
      'id': id,
      'title': 'S$id',
      'starts_at': DateTime(2026, 12, 11, h, m).toUtc().toIso8601String(),
      'ends_at': DateTime(2026, 12, 11, h, m).add(Duration(minutes: mins)).toUtc().toIso8601String(),
    });

void main() {
  final now = DateTime(2026, 12, 11, 9, 45);
  test('next on stage: the session on now, then the next two', () {
    final agenda = Agenda(items: [_item('d', 15, 0), _item('a', 8, 0), _item('b', 9, 30), _item('c', 10, 30), _item('e', 13, 0)]);
    final slots = nextOnStage(agenda, now);
    expect([for (final (i, on) in slots) '${i.id}${on ? '*' : ''}'], ['b*', 'c', 'e']);
  });

  test('event day is the phone\'s today', () {
    expect(isEventDay(DateTime(2026, 12, 11, 18), now), isTrue);
    expect(isEventDay(DateTime(2026, 12, 12, 1), now), isFalse);
    expect(isEventDay(null, now), isFalse);
  });
}
