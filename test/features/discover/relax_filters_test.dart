import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/domain/relax_filters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const today = '2026-12-11';

  test("X5's three: price, the month, the region", () {
    const f = EventFilters(
        q: 'robotics hackathon', when: EventWhen.thisWeekend, price: EventPrice.free, place: DiscoverPlace.near);
    final r = relaxations(f, region: 'Kerala', today: today);
    expect(r.map((x) => x.label), ['Any price', 'Any date in December', 'All of Kerala']);
    expect(r[0].filters.price, isNull);
    expect(r[1].filters.when, EventWhen.thisMonth);
    expect(r[2].filters.isNear, isFalse);
    expect(r.every((x) => x.filters.q == 'robotics hackathon'), isTrue);
    expect(noResultsSentence(f, city: 'Kochi', today: today),
        'No robotics hackathons in Kochi this weekend that are free.');
  });

  test('this month and picked days drop; topic and interest; no region', () {
    expect(relaxations(const EventFilters(when: EventWhen.thisMonth), today: today).single.label, 'Any date');
    expect(relaxations(const EventFilters(from: '2026-12-12', to: '2026-12-13'), today: today).single.label,
        'Any date');
    expect(relaxations(const EventFilters(topic: 'development', interest: 6), topicLabel: 'Development')
        .map((x) => x.label), ['All Development']);
    expect(relaxations(const EventFilters(topic: 'development')).single.filters.topic, isNull);
    expect(relaxations(const EventFilters(place: DiscoverPlace.near)).single.label, 'Everywhere');
  });

  test('the subject reads as a plural, or is quoted', () {
    expect(noResultsSentence(const EventFilters()), 'No events.');
    expect(noResultsSentence(const EventFilters(q: 'party')), 'No parties.');
    expect(noResultsSentence(const EventFilters(q: 'C++')), 'No events matching “C++”.');
    expect(noResultsSentence(const EventFilters(q: 'AI')), 'No events matching “AI”.');
    expect(noResultsSentence(const EventFilters(q: 'robotics')), 'No events matching “robotics”.');
    expect(noResultsSentence(const EventFilters(format: EventFormat.online, price: EventPrice.paid)),
        'No events online that are paid.');
  });
}
