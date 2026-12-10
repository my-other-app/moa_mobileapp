import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_empty.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/discover/domain/discover_days.dart';
import 'package:finnet/features/discover/domain/entities/discover_results.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/discover/presentation/providers/discover_place_provider.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/redesign/discover_event_row.dart';
import 'package:finnet/features/discover/presentation/redesign/explore_view.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/discover/presentation/widgets/filter_widgets.dart';
import 'package:finnet/features/topics/domain/entities/topic.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:finnet/shared/utils/image_url.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// The Explore tab (Figma X1): this week near the person, by type, and the
/// topics. Lists come from `/discover/events` (`when=this_week`, near the
/// kept place) and the week strip's dots from `/discover/calendar`; "See
/// all", a day, the calendar, search and filters open Find events.
class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key, this.today});

  /// Rows before "See all N events".
  static const rowsShown = 5;

  /// Topic tiles in the grid before "See all".
  static const topicsShown = 6;

  /// For tests; India's today otherwise.
  final String? today;

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  int? _category;

  /// The types the unfiltered week offered, kept so the chips stay put
  /// while one is picked.
  List<CategoryCount> _categories = const [];

  EventFilters get _filters =>
      EventFilters(when: EventWhen.thisWeek, category: _category, place: DiscoverPlace.near).normalized();

  void _openFind(EventFilters filters, {bool calendar = false}) =>
      context.push(findEventsLocation(filters, calendar: calendar));

  Future<void> _openFilters(DiscoverWhere where) async {
    final topics = ref.read(topicDirectoryProvider).valueOrNull ?? const <Topic>[];
    final picked = await showEventFilterSheet(
      context,
      filters: _filters,
      names: FilterNames(topics: topics, categories: _categories),
      where: where,
    );
    if (picked != null && mounted) _openFind(picked);
  }

  void _onTab(int tab) {
    switch (tab) {
      case 1:
        context.push(clubsDirectoryLocation());
      case 2:
        if (ref.read(isAuthenticatedProvider)) {
          context.go('/network');
        } else {
          startSignIn(context, ref);
        }
    }
  }

  List<ExploreDay> _days(String today, EventFilters filters) {
    final months = {monthOf(today), monthOf(addDays(today, 6))};
    final busy = <String>{};
    final base = filters.copyWith(when: null);
    for (final m in months) {
      final cal = ref.watch(calendarMonthProvider((filters: base, month: m))).valueOrNull;
      if (cal != null) busy.addAll(cal.busyDays);
    }
    return [
      for (var i = 0; i < 7; i++)
        () {
          final d = addDays(today, i);
          final at = DateTime.utc(int.parse(d.substring(0, 4)), int.parse(d.substring(5, 7)), int.parse(d.substring(8)));
          return (
            weekday: DateFormat('EEE').format(at).toUpperCase(),
            day: '${at.day}',
            today: i == 0,
            busy: busy.contains(d),
            onTap: () => _openFind(EventFilters.none.forDay(d)),
            label: [
              i == 0 ? 'Today' : DateFormat('EEEE d MMMM').format(at),
              if (busy.contains(d)) 'has events',
            ].join(', '),
          );
        }(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final filters = _filters;
    final state = ref.watch(eventSearchProvider(filters));
    final meta = state.meta;
    final where = meta?.where ?? ref.watch(discoverPlaceProvider).place ?? DiscoverWhere.unknown;
    if (_category == null && (meta?.categories.isNotEmpty ?? false) && _categories != meta!.categories) {
      _categories = meta.categories;
    }
    final shown = state.items.take(ExplorePage.rowsShown).toList();
    askSavedMarks(ref, shown);
    final topics = ref.watch(topicDirectoryProvider).valueOrNull ?? const <Topic>[];
    final today = widget.today ?? istDay();
    final total = state.total;
    final place = where.isPlaced ? ' ${nearPhrase(where)}' : '';

    final List<Widget> events;
    if (state.isLoading && state.isEmpty) {
      events = const [Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: AppSpinner()))];
    } else if (state.error != null && state.isEmpty) {
      events = [
        ErrorView(
          key: const ValueKey('explore-error'),
          message: state.error,
          onRetry: () => ref.read(eventSearchProvider(filters).notifier).refresh(),
        ),
      ];
    } else if (state.isEmpty) {
      events = [
        MoaEmptyState(
          key: const ValueKey('explore-empty'),
          title: 'Nothing on this week',
          body: _category == null
              ? 'No events in the next seven days yet. Clubs add new ones all the time.'
              : 'Nothing of this type in the next seven days.',
          actionLabel: 'Browse all events',
          onAction: () => _openFind(EventFilters(category: _category)),
        ),
      ];
    } else {
      events = [
        for (final e in shown)
          DiscoverEventRow(key: ValueKey('explore-event-${e.id}'), event: e),
      ];
    }

    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        return ColoredBox(
          color: c.bg,
          child: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () => ref.read(eventSearchProvider(filters).notifier).refresh(),
              child: ExploreView(
                key: const ValueKey('explore'),
                physics: const AlwaysScrollableScrollPhysics(),
                header: ExploreHeader(
                  onCalendar: () => _openFind(EventFilters.none, calendar: true),
                  onSearch: () => context.push('$findEventsPath?focus=search'),
                  onFilters: () => _openFilters(where),
                  tab: 0,
                  onTab: _onTab,
                ),
                days: _days(today, filters),
                onCalendar: () => _openFind(EventFilters.none, calendar: true),
                chips: _categories.isEmpty
                    ? const []
                    : [
                        MoaChip(
                          key: const ValueKey('explore-type-all'),
                          label: 'All',
                          selected: _category == null,
                          onTap: () => setState(() => _category = null),
                        ),
                        for (final t in _categories)
                          if ((t.upcoming ?? 1) > 0 || t.id == _category)
                            MoaChip(
                              key: ValueKey('explore-type-${t.id}'),
                              label: t.name,
                              selected: _category == t.id,
                              onTap: () => setState(() => _category = _category == t.id ? null : t.id),
                            ),
                      ],
                listTitle: 'Happening this week',
                listSubtitle: state.isEmpty ? null : '${plural(total, 'event')}$place',
                events: events,
                seeAllLabel: total > shown.length ? 'See all $total events' : null,
                onSeeAll: () => _openFind(filters),
                topics: [
                  for (final t in topics.take(ExplorePage.topicsShown))
                    MoaTopicTile(
                      key: ValueKey('explore-topic-${t.slug}'),
                      title: t.label,
                      subtitle: (t.upcomingEvents ?? 0) > 0 ? plural(t.upcomingEvents!, 'upcoming event') : null,
                      art: _image(t.iconType == 'image' ? t.icon : null),
                      width: double.infinity,
                      height: 232,
                      onTap: () => context.push(topicLocation(t.slug)),
                    ),
                ],
                onSeeAllTopics: () => context.push(topicsPath),
              ),
            ),
          ),
        );
      }),
    );
  }

  static ImageProvider? _image(Object? raw) {
    final url = imageUrlFrom(raw);
    return url == null ? null : NetworkImage(url);
  }
}
