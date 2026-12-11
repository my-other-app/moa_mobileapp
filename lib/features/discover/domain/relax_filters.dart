import 'package:finnet/features/discover/domain/discover_days.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';

/// One way to widen a search that found nothing (Figma X5's relax rows).
class FilterRelax {
  const FilterRelax(this.id, this.label, this.filters, {this.drop});

  /// Stable name for keys and tests: price, when, dates, format, category,
  /// interest, topic, place.
  final String id;
  final String label;
  final EventFilters filters;

  /// The server's name for the same widening in `relax[]` (batch 22 D3),
  /// when it counts exactly this; null when it does not (a "when" widened
  /// to the month, an interest widened to its topic: those are asked).
  final String? drop;
}

/// The ways to widen [f], in Figma's order (price, date, ...; the place
/// last). A "when" other than this month widens to the month ("Any date in
/// December"), anything else is dropped. Near widens to everywhere, named
/// for the region when known ("All of Kerala"; the owner's call, 11 Dec).
List<FilterRelax> relaxations(
  EventFilters f, {
  String? topicLabel,
  String? region,
  String? today,
}) {
  f = f.normalized();
  final month = (today ?? istDay()).substring(0, 7);
  final r = region?.trim() ?? '';
  return [
    if (f.price != null) FilterRelax('price', 'Any price', f.without(EventFilterKey.price), drop: 'price'),
    if (f.when != null)
      f.when == EventWhen.thisMonth
          ? FilterRelax('when', 'Any date', f.without(EventFilterKey.when), drop: 'when')
          : FilterRelax('when', 'Any date in ${monthWord(month)}', f.withWhen(EventWhen.thisMonth)),
    if (f.days != null) FilterRelax('dates', 'Any date', f.without(EventFilterKey.dates), drop: 'when'),
    if (f.format != null)
      FilterRelax('format', 'In person or online', f.without(EventFilterKey.format), drop: 'type'),
    if (f.category != null)
      FilterRelax('category', 'Any type', f.without(EventFilterKey.category), drop: 'category'),
    if (f.interest != null)
      FilterRelax('interest', topicLabel == null ? 'Any interest' : 'All $topicLabel',
          f.without(EventFilterKey.interest))
    else if (f.topic != null)
      FilterRelax('topic', 'Any topic', f.without(EventFilterKey.topic), drop: 'topic'),
    if (f.isNear)
      FilterRelax('place', r.isEmpty ? 'Everywhere' : 'All of $r', f.withPlace(DiscoverPlace.everywhere),
          drop: 'radius'),
  ];
}

/// What was asked for, in a sentence: "No robotics hackathons in Kochi this
/// weekend that are free." [city] only when the list is near a known place.
String noResultsSentence(EventFilters f, {String? city, String? category, String? today}) {
  f = f.normalized();
  final b = StringBuffer('No ${_subject(f.q, category)}');
  final c = city?.trim() ?? '';
  if (f.isNear && c.isNotEmpty) b.write(' in $c');
  if (f.when != null) {
    b.write(' ${f.when!.label.toLowerCase()}');
  } else if (f.days != null) {
    final d = f.days!;
    b.write(d.from == d.to ? ' on ${dayShort(d.from)}' : ' between ${rangeLabel(d.from, d.to, today: today)}');
  }
  if (f.format == EventFormat.online) b.write(' online');
  if (f.format == EventFormat.inPerson && !f.isNear) b.write(' in person');
  if (f.price == EventPrice.free) b.write(' that are free');
  if (f.price == EventPrice.paid) b.write(' that are paid');
  b.write('.');
  return b.toString();
}

final _plain = RegExp(r'^[A-Za-z][A-Za-z ]*[A-Za-z]$');
final _consonantY = RegExp(r'[^aeiou]y$');

/// "robotics hackathon" → "robotics hackathons"; words that do not read as
/// a plain noun are quoted: events matching "C++".
String _subject(String q, String? category) {
  if (q.isEmpty) return category == null ? 'events' : '${category.toLowerCase()} events';
  final last = q.split(' ').last;
  if (!_plain.hasMatch(q) || last.length < 3 || last == last.toUpperCase()) {
    return 'events matching “$q”';
  }
  final lower = last.toLowerCase();
  if (lower.endsWith('s') || lower.endsWith('x') || lower.endsWith('ch') || lower.endsWith('sh')) {
    return 'events matching “$q”';
  }
  if (_consonantY.hasMatch(lower)) return '${q.substring(0, q.length - 1)}ies';
  return '${q}s';
}
