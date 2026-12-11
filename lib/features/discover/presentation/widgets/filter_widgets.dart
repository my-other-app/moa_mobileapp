import 'package:flutter/material.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/discover/presentation/pages/clubs_directory_page.dart' show collegeShortName;
import 'package:finnet/features/discover/presentation/redesign/location_sheet_view.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/core/themes/app_colors.dart';
import 'package:finnet/features/discover/domain/discover_cities.dart';
import 'package:finnet/features/discover/domain/discover_days.dart';
import 'package:finnet/features/discover/domain/entities/discover_results.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/providers/discover_place_provider.dart';
import 'package:finnet/features/discover/data/device_location.dart';
import 'package:finnet/features/discover/data/place_counts_api.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/redesign/filter_sheet_view.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/profile/domain/entities/profile_entity.dart';
import 'package:finnet/features/topics/domain/entities/topic.dart';
import 'package:finnet/features/topics/domain/topic_filter.dart';
import 'package:finnet/features/topics/domain/topic_rules.dart';
import 'package:finnet/features/topics/presentation/widgets/topic_filter_bar.dart';
import 'package:finnet/shared/widgets/app_actions_sheet.dart';
import 'package:finnet/shared/widgets/app_chip.dart';

const _ink = Color(0xFF1E1E1E);

// --- Where ----------------------------------------------------------------------

/// "Near Thiruvananthapuram", or "Near you" when the city is not known.
String nearLabel(DiscoverWhere where) {
  final city = where.city?.trim() ?? '';
  return city.isEmpty ? 'Near you' : 'Near $city';
}

/// "near Thiruvananthapuram", or "near you".
String nearPhrase(DiscoverWhere where) =>
    nearLabel(where).replaceFirst('Near', 'near');

/// "Near Thiruvananthapuram ▾" or "Everywhere ▾": what the list is about.
///
/// The app never asks for the phone's location (the owner's call): near is
/// the place the app keeps -- the connection's first guess, or a city the
/// person picks here. Picking a city, or asking the connection to guess
/// again, changes it for every list, and this one shows what is near it.
class WherePill extends ConsumerWidget {
  const WherePill({
    super.key,
    required this.where,
    required this.place,
    required this.onChanged,
    this.moa = false,
    this.onOnline,
    this.online = false,
  });

  final DiscoverWhere where;
  final DiscoverPlace place;
  final ValueChanged<DiscoverPlace> onChanged;

  /// X9's "Online only" (Find events): offered when given.
  final VoidCallback? onOnline;

  /// The list is online events only now.
  final bool online;

  /// The redesign's look (X3): a chip, lime with a check when near.
  final bool moa;

  String get _label {
    if (place != DiscoverPlace.near) return 'Everywhere';
    // The redesign's chip names the city alone (X5 "Kochi").
    final city = where.city?.trim() ?? '';
    return moa && city.isNotEmpty ? city : nearLabel(where);
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final college = ref.read(isAuthenticatedProvider) ? ref.read(profileProvider).profile?.organization : null;
    final picked = await showWhereSheet(context,
        where: where, place: place, college: college, offerOnline: onOnline != null, online: online);
    final places = ref.read(discoverPlaceProvider.notifier);
    switch (picked) {
      case null:
        return;
      case OnlinePick():
        onOnline?.call();
      case PlacePick(:final place):
        if (place != this.place) onChanged(place);
      case CityPick(:final city):
        places.pick(city);
        onChanged(DiscoverPlace.near);
      case CurrentLocationPick():
        await useMyLocation(ref);
        onChanged(DiscoverPlace.near);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (moa) {
      return Semantics(
        button: true,
        label: 'Where: $_label. Change',
        excludeSemantics: true,
        child: KeyedSubtree(
          key: const ValueKey('discover-where'),
          child: MoaChip(label: _label, selected: place == DiscoverPlace.near, onTap: () => _open(context, ref)),
        ),
      );
    }
    return Semantics(
      button: true,
      label: 'Where: $_label. Change',
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('discover-where'),
        borderRadius: BorderRadius.circular(20),
        onTap: () => _open(context, ref),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                place == DiscoverPlace.near
                    ? Icons.near_me_outlined
                    : Icons.public,
                size: 16,
                color: _ink,
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 170),
                child: Text(
                  _label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: _ink),
                ),
              ),
              const Icon(Icons.arrow_drop_down, size: 18, color: _ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// What was chosen in the place sheet.
sealed class WherePick {
  const WherePick();
}

/// Near the place the lists are about, or everywhere.
class PlacePick extends WherePick {
  const PlacePick(this.place);
  final DiscoverPlace place;
}

/// A city, to be the place instead.
class CityPick extends WherePick {
  const CityPick(this.city);
  final DiscoverCity city;
}

/// "Use my current location": the phone's place ([useMyLocation]).
class CurrentLocationPick extends WherePick {
  const CurrentLocationPick();
}

/// X9's "Use my current location": asks for the phone's place (while in
/// use; the permission prompt comes now, on this tap, and only once). Off
/// or refused: the connection guesses again, as before (owner, 11 Dec).
Future<void> useMyLocation(WidgetRef ref) async {
  final point = await ref.read(deviceLocationProvider).current();
  final places = ref.read(discoverPlaceProvider.notifier);
  if (point != null) {
    places.here(point);
  } else {
    places.guessAgain();
  }
}

/// Online events only (X9's "Online only"): the list's format, everywhere.
class OnlinePick extends WherePick {
  const OnlinePick();
}

/// Old and local names of the cities, as a college's name or address may
/// spell them.
const _cityAliases = {
  'trivandrum': 'thiruvananthapuram',
  'thiruvananthapuram': 'thiruvananthapuram',
  'cochin': 'kochi',
  'ernakulam': 'kochi',
  'kochi': 'kochi',
  'calicut': 'kozhikode',
  'kozhikode': 'kozhikode',
  'trichur': 'thrissur',
  'thrissur': 'thrissur',
  'quilon': 'kollam',
  'kollam': 'kollam',
  'alleppey': 'alappuzha',
  'alappuzha': 'alappuzha',
  'palghat': 'palakkad',
  'palakkad': 'palakkad',
  'kannur': 'kannur',
  'cannanore': 'kannur',
  'kottayam': 'kottayam',
  'malappuram': 'malappuram',
};

/// The city a college is in: from its point or city when sent, else when
/// its name or address names one we know.
DiscoverCity? collegeCity(Organization? college) {
  if (college == null) return null;
  // The organisation's own place first, when the server sends it.
  final lat = college.lat, lng = college.lng;
  if (lat != null && lng != null) {
    final near = nearestCity((lat: lat, lng: lng));
    if (near != null) return near;
  }
  final city = college.city?.trim().toLowerCase() ?? '';
  return (city.isEmpty ? null : _cityIn(city)) ??
      _cityIn('${college.name} ${college.address ?? ''}'.toLowerCase());
}

DiscoverCity? _cityIn(String text) {
  for (final e in _cityAliases.entries) {
    if (RegExp('\\b${e.key}\\b').hasMatch(text)) {
      return discoverCities.where((c) => c.slug == e.value).firstOrNull;
    }
  }
  for (final c in discoverCities) {
    if (text.contains(c.name.toLowerCase())) return c;
  }
  return null;
}

/// One row of the place sheet and what choosing it means.
typedef WhereChoice = ({String id, MoaIcons icon, String title, String detail, WherePick pick});

/// X9's rows, in order: the person's college (when its city is known), the
/// place the app keeps when it is not one of the cities, three cities (the
/// place's own, then the region's), everywhere in the region, online only
/// ([offerOnline]), then the other cities. With [counts] (D2) a city's
/// detail is its upcoming events ("57 events"); without, what the row is.
List<WhereChoice> whereChoices(DiscoverWhere where,
    {Organization? college, bool offerOnline = false, PlaceCounts counts = const PlaceCounts()}) {
  String? events(PlaceCount? c) => c == null
      ? null
      : '${formatTotal(c.upcoming, capped: c.capped)} ${c.upcoming == 1 && !c.capped ? 'event' : 'events'}';
  final region = (where.region?.trim().isNotEmpty ?? false) ? where.region!.trim() : 'Kerala';
  final home = collegeCity(college);
  final city = where.city?.trim() ?? '';
  final known = discoverCities.any((c) => c.name.toLowerCase() == city.toLowerCase());
  WhereChoice cityRow(DiscoverCity c) =>
      (id: 'city-${c.slug}', icon: MoaIcons.mapPin, title: c.name, detail: events(counts.cities[c.slug]) ?? c.state, pick: CityPick(c));
  // The place's own city first, then the region's, then the rest; three
  // before "Everywhere" as Figma shows, the others after it.
  final cities = [
    for (final c in discoverCities)
      if (c != home && c.name.toLowerCase() == city.toLowerCase()) c,
    for (final c in discoverCities)
      if (c != home && c.name.toLowerCase() != city.toLowerCase() && c.state == region) c,
    for (final c in discoverCities)
      if (c != home && c.name.toLowerCase() != city.toLowerCase() && c.state != region) c,
  ];
  return [
    if (home != null)
      (
        id: 'college',
        icon: MoaIcons.graduationCap,
        title: 'Near ${collegeShortName(college!.name)} · ${home.name}',
        detail: switch (events(counts.cities[home.slug])) { final n? => 'Your college · $n', _ => 'Your college' },
        pick: CityPick(home),
      ),
    if (where.isPlaced && city.isNotEmpty && !known)
      (id: 'near', icon: MoaIcons.mapPin, title: 'Near $city', detail: 'Where we think you are', pick: const PlacePick(DiscoverPlace.near)),
    for (final c in cities.take(3)) cityRow(c),
    (
      id: 'everywhere',
      icon: MoaIcons.globe,
      title: 'Everywhere in $region',
      detail: 'Every event, wherever it is',
      pick: const PlacePick(DiscoverPlace.everywhere),
    ),
    if (offerOnline)
      (
        id: 'online',
        icon: MoaIcons.video,
        title: 'Online only',
        detail: events(counts.online) ?? 'Join from anywhere',
        pick: const OnlinePick(),
      ),
    for (final c in cities.skip(3)) cityRow(c),
  ];
}

/// Which row stands for what the list is about now.
String whereChosen(List<WhereChoice> choices, DiscoverWhere where, DiscoverPlace place, {bool online = false}) {
  bool has(String id) => choices.any((c) => c.id == id);
  if (online && has('online')) return 'online';
  if (place == DiscoverPlace.everywhere) return 'everywhere';
  final city = where.city?.trim().toLowerCase() ?? '';
  for (final c in choices) {
    if (c.pick case CityPick(city: final dc) when dc.name.toLowerCase() == city) return c.id;
  }
  return has('near') ? 'near' : '';
}

/// The place sheet (Figma X9): "Use my current location" closes it with
/// [CurrentLocationPick] (the caller asks for the phone's place); a row is
/// chosen, DONE applies it.
Future<WherePick?> showWhereSheet(
  BuildContext context, {
  required DiscoverWhere where,
  required DiscoverPlace place,
  Organization? college,
  bool offerOnline = false,
  bool online = false,
}) {
  return showModalBottomSheet<WherePick>(
    context: context,
    isScrollControlled: true,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    barrierColor: moaSheetScrim,
    builder: (sheetContext) => Padding(
      // Figma's sheet starts 184 px down a 852 px phone.
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(sheetContext).top + 130),
      child: _WhereSheet(where: where, place: place, college: college, offerOnline: offerOnline, online: online),
    ),
  );
}

class _WhereSheet extends ConsumerStatefulWidget {
  const _WhereSheet({
    required this.where,
    required this.place,
    required this.college,
    required this.offerOnline,
    required this.online,
  });

  final DiscoverWhere where;
  final DiscoverPlace place;
  final Organization? college;
  final bool offerOnline;
  final bool online;

  @override
  ConsumerState<_WhereSheet> createState() => _WhereSheetState();
}

class _WhereSheetState extends ConsumerState<_WhereSheet> {
  List<WhereChoice> _choicesWith(PlaceCounts counts) =>
      whereChoices(widget.where, college: widget.college, offerOnline: widget.offerOnline, counts: counts);
  late List<WhereChoice> _choices = _choicesWith(const PlaceCounts());
  late final String _initial = whereChosen(_choices, widget.where, widget.place, online: widget.online);
  late String _chosen = _initial;

  @override
  Widget build(BuildContext context) {
    // The counts come in after the sheet opens; the rows stay the same.
    final counts = ref.watch(placeCountsProvider).valueOrNull;
    if (counts != null) _choices = _choicesWith(counts);
    return MoaThemeScope(
      child: LocationSheetView(
        onClose: () => Navigator.of(context).pop(),
        onCurrent: () => Navigator.of(context).pop(const CurrentLocationPick()),
        options: [
          for (final c in _choices)
            (
              key: ValueKey('discover-where-${c.id}'),
              icon: c.icon,
              title: c.title,
              detail: c.detail,
              selected: c.id == _chosen,
              onTap: () => setState(() => _chosen = c.id),
            ),
        ],
        onDone: () {
          if (_chosen == _initial) {
            Navigator.of(context).pop();
            return;
          }
          Navigator.of(context).pop(_choices.firstWhere((c) => c.id == _chosen).pick);
        },
      ),
    );
  }
}

// --- Removable chips --------------------------------------------------------------

/// Names for what a filter holds: the topics directory and the list's own
/// facets.
class FilterNames {
  const FilterNames({this.topics = const [], this.categories = const []});

  final List<Topic> topics;
  final List<CategoryCount> categories;

  Topic? topic(String? slug) => topicNamed(slug, topics);

  Interest? interest(int? id) => id == null
      ? null
      : interestsOf(topics).where((i) => i.id == id).firstOrNull;

  String category(int? id) =>
      categories.where((c) => c.id == id).firstOrNull?.name ?? 'Event type';
}

/// The filters on, each a chip that takes itself off.
class EventFilterChips extends StatelessWidget {
  const EventFilterChips({
    super.key,
    required this.filters,
    required this.names,
    required this.onChanged,
  });

  final EventFilters filters;
  final FilterNames names;
  final ValueChanged<EventFilters> onChanged;

  String _label(EventFilterKey key) => eventFilterLabel(filters, names, key);

  @override
  Widget build(BuildContext context) {
    final keys = filters.activeKeys;
    if (keys.isEmpty) return const SizedBox.shrink();
    return _ChipRow(
      chips: [
        for (final key in keys)
          _RemovableChip(
            key: ValueKey('filter-chip-${key.name}'),
            label: _label(key),
            onRemove: () => onChanged(filters.without(key)),
          ),
        if (keys.length > 1)
          _ClearChip(onTap: () => onChanged(filters.cleared())),
      ],
    );
  }
}

/// What the chip for an active filter says ("This week", "Free", a topic).
String eventFilterLabel(EventFilters f, FilterNames names, EventFilterKey key) {
    switch (key) {
      case EventFilterKey.when:
        return f.when!.label;
      case EventFilterKey.dates:
        final d = f.days!;
        return rangeLabel(d.from, d.to);
      case EventFilterKey.format:
        return f.format!.label;
      case EventFilterKey.price:
        return f.price!.label;
      case EventFilterKey.category:
        return names.category(f.category);
      case EventFilterKey.topic:
        return [for (final t in f.topics) names.topic(t)?.label ?? t].join(', ');
      case EventFilterKey.interest:
        return names.interest(f.interest)?.name ?? 'Interest';
      case EventFilterKey.radius:
        return 'Within ${f.radiusKm} km';
    }
}

class ClubFilterChips extends StatelessWidget {
  const ClubFilterChips({
    super.key,
    required this.filters,
    required this.names,
    required this.onChanged,
  });

  final ClubFilters filters;
  final FilterNames names;
  final ValueChanged<ClubFilters> onChanged;

  @override
  Widget build(BuildContext context) {
    final keys = filters.activeKeys;
    if (keys.isEmpty) return const SizedBox.shrink();
    String label(ClubFilterKey key) => switch (key) {
          ClubFilterKey.topic =>
            names.topic(filters.topic)?.label ?? filters.topic!,
          ClubFilterKey.interest =>
            names.interest(filters.interest)?.name ?? 'Interest',
          ClubFilterKey.radius => 'Within ${filters.radiusKm} km',
        };
    return _ChipRow(
      chips: [
        for (final key in keys)
          _RemovableChip(
            key: ValueKey('filter-chip-${key.name}'),
            label: label(key),
            onRemove: () => onChanged(filters.without(key)),
          ),
        if (keys.length > 1)
          _ClearChip(onTap: () => onChanged(filters.cleared())),
      ],
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.chips});

  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppChip.touch,
      child: ListView.separated(
        key: const ValueKey('active-filter-chips'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) => Center(child: chips[i]),
      ),
    );
  }
}

class _RemovableChip extends StatelessWidget {
  const _RemovableChip(
      {super.key, required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return AppChip(
      label: label,
      selected: true,
      trailingIcon: Icons.close,
      semanticsLabel: 'Remove $label',
      onTap: onRemove,
    );
  }
}

class _ClearChip extends StatelessWidget {
  const _ClearChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      key: const ValueKey('filter-chip-clear'),
      onPressed: onTap,
      child: const Text('Clear all'),
    );
  }
}

// --- The sheet ------------------------------------------------------------------

String _keyOf(Object? option) => switch (option) {
      null => 'any',
      Enum e => e.name,
      _ => '$option',
    };

/// A row of single-choice chips with a title.
class _ChoiceSection<T> extends StatelessWidget {
  const _ChoiceSection({
    required this.title,
    required this.options,
    required this.value,
    required this.onChanged,
    this.keyPrefix,
  });

  final String title;
  final List<(T?, String)> options;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(),
              style: const TextStyle(fontSize: 20, fontFamily: 'BebasNeue')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (option, label) in options)
                AppChip(
                  key: keyPrefix == null
                      ? null
                      : ValueKey('$keyPrefix-${_keyOf(option)}'),
                  label: label,
                  selected: value == option,
                  onSelected: (_) => onChanged(option),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The distance slider's stops (Figma X4): 5, 25 and 50 km around the
/// place, then the whole region (no distance: everywhere).
const sheetRadii = [5, 25, 50];

/// The slider's stop for [f]: near with a radius, the nearest stop (the
/// server's own 50 when none is set); everywhere, the last.
int distanceStop(EventFilters f) {
  if (!f.isNear) return sheetRadii.length;
  final r = f.radiusKm ?? 50;
  var best = 0;
  for (var i = 1; i < sheetRadii.length; i++) {
    if ((sheetRadii[i] - r).abs() < (sheetRadii[best] - r).abs()) best = i;
  }
  return best;
}

/// The events' filters (Figma X4), edited as a draft: SHOW N EVENTS
/// applies them, closing the sheet leaves them as they were. N is the
/// draft's own count, asked as it changes.
Future<EventFilters?> showEventFilterSheet(
  BuildContext context, {
  required EventFilters filters,
  required FilterNames names,
  required DiscoverWhere where,
  bool calendar = false,
}) {
  return showModalBottomSheet<EventFilters>(
    context: context,
    isScrollControlled: true,
    useSafeArea: false,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x80111827),
    builder: (sheetContext) => Padding(
      // Figma's sheet starts 110 px down a 852 px phone.
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(sheetContext).top + 56),
      child: _EventFilterSheet(
        initial: filters,
        names: names,
        where: where,
        calendar: calendar,
      ),
    ),
  );
}

class _EventFilterSheet extends ConsumerStatefulWidget {
  const _EventFilterSheet({
    required this.initial,
    required this.names,
    required this.where,
    required this.calendar,
  });

  final EventFilters initial;
  final FilterNames names;
  final DiscoverWhere where;
  final bool calendar;

  @override
  ConsumerState<_EventFilterSheet> createState() => _EventFilterSheetState();
}

class _EventFilterSheetState extends ConsumerState<_EventFilterSheet> {
  late EventFilters _draft = widget.initial;

  void _set(EventFilters next) => setState(() => _draft = next);

  Future<void> _pickDates() async {
    final today = dayAsDate(istDay());
    final days = _draft.days;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 2, 12, 31),
      initialDateRange: days == null
          ? null
          : DateTimeRange(start: dayAsDate(days.from), end: dayAsDate(days.to)),
      helpText: 'Pick the days',
    );
    if (picked == null || !mounted) return;
    final from = dayFromDate(picked.start);
    var to = dayFromDate(picked.end);
    // The server takes at most a year.
    if (daysBetween(from, to) > 365) to = addDays(from, 365);
    _set(_draft.withDays(from, to));
  }

  @override
  Widget build(BuildContext context) {
    final names = widget.names;
    final days = _draft.days;
    final when = days == null ? _draft.when : null;
    // The draft's count; nothing while it is being asked.
    final count = ref.watch(eventSearchProvider(_draft));
    final total = count.isLoading && count.items.isEmpty ? null : count.total;
    final counted = total == null
        ? null
        : '${formatTotal(total, capped: count.capped)} ${total == 1 && !count.capped ? 'event' : 'events'}';
    final where = widget.where;
    final place = where.city?.trim().isNotEmpty == true ? where.city!.trim() : 'you';
    final region = where.region?.trim().isNotEmpty == true ? where.region!.trim() : 'Anywhere';
    final stop = distanceStop(_draft);
    final interest = names.interest(_draft.interest);

    FilterChipData chip(String key, String label, bool on, VoidCallback onTap) =>
        (key: ValueKey(key), label: label, selected: on, onTap: onTap);

    final sections = <Widget>[
      if (!widget.calendar)
        FilterChipSection(title: 'When', chips: [
          for (final w in EventWhen.values)
            // Figma's four; a link's "this week" or "next week" shows
            // while it is the one picked.
            if (const {EventWhen.today, EventWhen.tomorrow, EventWhen.thisWeekend, EventWhen.thisMonth}
                    .contains(w) ||
                when == w)
              chip('sheet-when-${w.name}', w.label, when == w,
                  () => _set(_draft.withWhen(when == w ? null : w))),
          chip('sheet-pick-dates', days == null ? 'Pick dates' : rangeLabel(days.from, days.to), days != null,
              _pickDates),
        ]),
      FilterChipSection(title: 'Price', chips: [
        chip('sheet-price-any', 'Any', _draft.price == null, () => _set(_draft.copyWith(price: null))),
        for (final p in EventPrice.values)
          chip('sheet-price-${p.name}', p.label, _draft.price == p,
              () => _set(_draft.copyWith(price: _draft.price == p ? null : p))),
      ]),
      FilterChipSection(title: 'How', chips: [
        for (final f in EventFormat.values)
          chip('sheet-format-${f.name}', f.label, _draft.format == f,
              () => _set(_draft.copyWith(format: _draft.format == f ? null : f))),
      ]),
      if (names.topics.isNotEmpty)
        FilterChipSection(title: 'Topic', chips: [
          for (final t in names.topics)
            // Several at once, as Figma shows (owner, 11 Dec).
            chip('sheet-topic-${t.slug}', t.label, _draft.topics.contains(t.slug),
                () => _set(_draft.toggleTopic(t.slug))),
          if (interest != null)
            chip('sheet-interest-${interest.id}', interest.name, true,
                () => _set(_draft.copyWith(interest: null))),
        ]),
      FilterDistance(
        summary: stop == sheetRadii.length ? region : 'Within ${sheetRadii[stop]} km of $place',
        stops: [for (final r in sheetRadii) '$r km', region],
        index: stop,
        onChanged: (i) => _set(i == sheetRadii.length
            ? _draft.withPlace(DiscoverPlace.everywhere)
            : _draft.withPlace(DiscoverPlace.near).copyWith(radiusKm: sheetRadii[i])),
      ),
    ];

    return FilterSheetView(
      subtitle: counted == null ? null : 'Showing $counted',
      sections: sections,
      showLabel: counted == null ? 'Show events' : 'Show $counted',
      onShow: () => Navigator.of(context).pop(_draft),
      onReset: _draft.activeCount == 0 && _draft.place == widget.initial.place
          ? null
          : () => _set(_draft.cleared()),
    );
  }
}

/// The clubs' order, topic and distance, as a draft.
Future<ClubFilters?> showClubFilterSheet(
  BuildContext context, {
  required ClubFilters filters,
  required FilterNames names,
  required DiscoverWhere where,
}) {
  return showModalBottomSheet<ClubFilters>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    showDragHandle: true,
    builder: (_) =>
        _ClubFilterSheet(initial: filters, names: names, where: where),
  );
}

class _ClubFilterSheet extends StatefulWidget {
  const _ClubFilterSheet({
    required this.initial,
    required this.names,
    required this.where,
  });

  final ClubFilters initial;
  final FilterNames names;
  final DiscoverWhere where;

  @override
  State<_ClubFilterSheet> createState() => _ClubFilterSheetState();
}

class _ClubFilterSheetState extends State<_ClubFilterSheet> {
  late ClubFilters _draft = widget.initial;

  void _set(ClubFilters next) => setState(() => _draft = next);

  @override
  Widget build(BuildContext context) {
    final names = widget.names;
    final topics = names.topics;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, controller) => Column(
        children: [
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                const Text('SORT AND FILTER',
                    style: TextStyle(fontSize: 28, fontFamily: 'BebasNeue')),
                const SizedBox(height: 12),
                _ChoiceSection<ClubSort>(
                  title: 'Sort by',
                  keyPrefix: 'sheet-club-sort',
                  options: [
                    for (final s in ClubSort.values)
                      if (s != ClubSort.nearby || _draft.isNear)
                        (s == ClubSort.popular ? null : s, s.label),
                  ],
                  value: _draft.sort,
                  onChanged: (s) => _set(_draft.copyWith(sort: s)),
                ),
                if (topics.isNotEmpty) ...[
                  Text(
                    topicsWorthShowing(topics) ? 'TOPIC' : 'INTEREST',
                    style:
                        const TextStyle(fontSize: 20, fontFamily: 'BebasNeue'),
                  ),
                  const SizedBox(height: 8),
                  Transform.translate(
                    offset: const Offset(-16, 0),
                    child: SizedBox(
                      width: MediaQuery.sizeOf(context).width,
                      child: TopicFilterBar(
                        topics: topics,
                        filter: TopicFilter(
                          topic: names.topic(_draft.topic),
                          interest: names.interest(_draft.interest),
                        ),
                        topicCount: (t) => t.clubs,
                        topicCountUnit: 'clubs',
                        onChanged: (f) => _set(_draft.copyWith(
                          topic: f.topic?.slug,
                          interest: f.interest?.id,
                        )),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_draft.isNear)
                  _ChoiceSection<int>(
                    title: 'Distance',
                    keyPrefix: 'sheet-radius',
                    options: [
                      (null, 'Any distance'),
                      for (final r in radiusOptions) (r, 'Within $r km'),
                    ],
                    value: _draft.radiusKm,
                    onChanged: (r) => _set(_draft.copyWith(radiusKm: r)),
                  )
                else
                  TextButton(
                    key: const ValueKey('sheet-go-near'),
                    onPressed: () =>
                        _set(_draft.copyWith(place: DiscoverPlace.near)),
                    child: Text('Show clubs ${nearPhrase(widget.where)}, '
                        'to sort by distance'),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  TextButton(
                    key: const ValueKey('sheet-clear'),
                    onPressed: _draft.activeCount == 0
                        ? null
                        : () => _set(_draft.cleared()),
                    child: const Text('Clear'),
                  ),
                  const Spacer(),
                  FilledButton(
                    key: const ValueKey('sheet-apply'),
                    style: FilledButton.styleFrom(
                      textStyle: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                    ),
                    onPressed: () => Navigator.of(context).pop(_draft),
                    child: const Text('Show clubs'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- The order --------------------------------------------------------------------

/// "Sort: Date ▾", offering what makes sense now.
class EventSortMenu extends StatelessWidget {
  const EventSortMenu(
      {super.key, required this.filters, required this.onChanged, this.child});

  final EventFilters filters;
  final ValueChanged<EventFilters> onChanged;

  /// The trigger, in place of "Sort: Date" (X3's "Soonest first ⌄").
  final Widget? child;

  EventSort get _current =>
      filters.sort ??
      (filters.q.isNotEmpty ? EventSort.relevance : EventSort.date);

  @override
  Widget build(BuildContext context) {
    return AppMenuButton<EventSort>(
      key: const ValueKey('discover-sort'),
      tooltip: 'Sort',
      title: 'Sort by',
      onSelected: (s) => onChanged(filters.copyWith(sort: s)),
      actions: () => [
        for (final (sort, enabled) in eventSortChoices(filters))
          AppAction<EventSort>(
            key: ValueKey('discover-sort-${sort.param}'),
            value: sort,
            label: sort.label,
            enabled: enabled,
            selected: sort == _current,
            subtitle: enabled ? null : 'Show what is near you first',
          ),
      ],
      child: child ?? Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.sort, size: 18, color: _ink),
            const SizedBox(width: 4),
            Text('Sort: ${_current.label}',
                style: const TextStyle(fontSize: 13, color: _ink)),
          ],
        ),
      ),
    );
  }
}

/// The order a list is in, as X3's trigger says it ("Soonest first").
String eventSortPhrase(EventFilters filters) =>
    switch (filters.sort ?? (filters.q.isNotEmpty ? EventSort.relevance : EventSort.date)) {
      EventSort.relevance => 'Best match',
      EventSort.date => 'Soonest first',
      EventSort.distance => 'Nearest first',
      EventSort.popular => 'Most popular',
    };

/// "Filters (2)".
class FiltersButton extends StatelessWidget {
  const FiltersButton({
    super.key,
    required this.count,
    required this.onTap,
    this.label = 'Filters',
  });

  final int count;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = count > 0 ? '$label ($count)' : label;
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('discover-filters'),
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: count > 0 ? AppColors.paleYellow : null,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.tune, size: 16, color: _ink),
              const SizedBox(width: 4),
              Text(text, style: const TextStyle(fontSize: 13, color: _ink)),
            ],
          ),
        ),
      ),
    );
  }
}
