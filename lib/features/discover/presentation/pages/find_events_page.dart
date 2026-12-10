import 'package:flutter/material.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/discover/presentation/redesign/discover_event_row.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/network/data/network_api.dart';
import 'package:finnet/features/network/domain/network.dart';
import 'package:finnet/features/network/domain/network_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/features/discover/domain/discover_days.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/discover/presentation/providers/discover_place_provider.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_calendar.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_sections.dart';
import 'package:finnet/features/discover/presentation/widgets/filter_widgets.dart';
import 'package:finnet/features/topics/domain/entities/topic.dart';
import 'package:finnet/features/topics/domain/topic_emoji.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:finnet/features/topics/presentation/widgets/topic_chips.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/widgets/fade_switch.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';


/// Find events: search, the filters (when, price, online or in person,
/// topic and interest, type, distance) and the order, as a list or a
/// month's calendar -- the website's `/events`, natively.
///
/// The filters are the screen's address (`/discover/events?when=today`);
/// changing one shows a new list, and the screen keeps them while an event
/// is open on top of it.
class FindEventsPage extends ConsumerStatefulWidget {
  const FindEventsPage({
    super.key,
    this.initialFilters = EventFilters.none,
    this.calendar = false,
    this.month,
    this.focusSearch = false,
    this.today,
  });

  /// From the route's parameters.
  factory FindEventsPage.fromParams(Map<String, String> params, {Key? key}) =>
      FindEventsPage(
        key: key,
        initialFilters: EventFilters.fromParams(params),
        calendar: params['view'] == 'calendar',
        month: isMonth(params['month']) ? params['month'] : null,
        focusSearch: params['focus'] == 'search',
      );

  final EventFilters initialFilters;
  final bool calendar;
  final String? month;
  final bool focusSearch;

  /// For tests; India's today otherwise.
  final String? today;

  @override
  ConsumerState<FindEventsPage> createState() => _FindEventsPageState();
}

class _FindEventsPageState extends ConsumerState<FindEventsPage> {
  late EventFilters _filters = widget.initialFilters.normalized();
  late final bool _calendar = widget.calendar;
  late String _month =
      widget.month ?? monthOf(_filters.days?.from ?? widget.today ?? istDay());
  String? _day;
  late final TextEditingController _search =
      TextEditingController(text: _filters.q);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _apply(EventFilters next) {
    final normalized = next.normalized();
    if (normalized == _filters) return;
    setState(() => _filters = normalized);
    if (_search.text != normalized.q) _search.text = normalized.q;
  }

  Future<void> _openSheet(FilterNames names, DiscoverWhere where) async {
    final picked = await showEventFilterSheet(
      context,
      filters: _filters,
      names: names,
      where: where,
      calendar: _calendar,
    );
    if (picked != null && mounted) _apply(picked);
  }

  void _onTab(int tab) {
    switch (tab) {
      case 1:
        context.push(clubsDirectoryLocation(ClubFilters(q: _filters.q)));
      case 2:
        if (ref.read(isAuthenticatedProvider)) {
          context.go(networkLocation);
        } else {
          startSignIn(context, ref);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(eventSearchProvider(_filters));
    final topics = ref.watch(topicDirectoryProvider).valueOrNull ?? const [];
    final meta = state.meta;
    // The place the answer is about; while it is on its way, the place the
    // app keeps, which it is being asked about.
    final where = meta?.where ??
        ref.watch(discoverPlaceProvider).place ??
        DiscoverWhere.unknown;
    // Without a place the server drops the radius: near is everything, and
    // the chip says so.
    final unplaced = meta != null && !meta.where.isPlaced;
    final names =
        FilterNames(topics: topics, categories: meta?.categories ?? const []);
    final q = _filters.q;
    // The words' matches in the other two lists, counted (X3's toggle).
    final clubs = q.isEmpty ? null : ref.watch(clubSearchProvider(ClubFilters(q: q)));
    final people = q.isEmpty ? null : ref.watch(_peopleCountProvider(q)).valueOrNull;
    String tab(String label, int? n) => n == null ? label : '$label · ${formatCount(n)}';
    final near = _filters.isNear && !unplaced;
    final keys = _filters.activeKeys;

    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            bottom: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const SizedBox(height: MoaSpace.s8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
                child: _calendar
                    ? SizedBox(
                        height: 44,
                        child: Row(children: [
                          MoaSquareIconButton(
                              icon: MoaIcons.chevronLeft,
                              onTap: () => Navigator.of(context).maybePop(),
                              semanticLabel: 'Back'),
                          Expanded(
                            child: Center(
                              child: Text('CALENDAR', style: MoaType.buttonMd.copyWith(color: c.ink)),
                            ),
                          ),
                          MoaSquareIconButton(
                            key: const ValueKey('discover-filters'),
                            icon: MoaIcons.slidersHorizontal,
                            onTap: () => _openSheet(names, where),
                            semanticLabel: 'Filters',
                            badge: _filters.activeCount > 0,
                          ),
                        ]),
                      )
                    : FindEventsSearchRow(
                        backKey: const ValueKey('discover-back'),
                        filtersKey: const ValueKey('discover-filters'),
                        onBack: () => Navigator.of(context).maybePop(),
                        onFilters: () => _openSheet(names, where),
                        filtersOn: _filters.activeCount > 0,
                        search: MoaSearchField(
                          key: const ValueKey('discover-search'),
                          controller: _search,
                          autofocus: widget.focusSearch,
                          maxLength: maxSearchLength,
                          hint: 'Search events, clubs, people…',
                          onSubmitted: (q) => _apply(_filters.copyWith(q: q)),
                        ),
                      ),
              ),
              if (!_calendar) ...[
                const SizedBox(height: MoaSpace.s16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
                  child: MoaToggleTabs(
                    labels: [
                      tab('EVENTS', q.isEmpty || state.isLoading ? null : state.total),
                      tab('CLUBS', clubs == null || clubs.isLoading ? null : clubs.total),
                      tab('PEOPLE', people),
                    ],
                    selected: 0,
                    onSelect: _onTab,
                  ),
                ),
              ],
              if (near || keys.isNotEmpty) ...[
                const SizedBox(height: MoaSpace.s16),
                MoaRail(
                  key: const ValueKey('discover-active-filters'),
                  height: 38,
                  gap: MoaSpace.s8,
                  children: [
                    if (near)
                      WherePill(
                        moa: true,
                        where: where,
                        place: _filters.place,
                        onChanged: (p) => _apply(_filters.withPlace(p)),
                      ),
                    for (final key in keys)
                      MoaChip(
                        key: ValueKey('filter-chip-${key.name}'),
                        label: eventFilterLabel(_filters, names, key),
                        selected: true,
                        onTap: () => _apply(_filters.without(key)),
                      ),
                    MoaClearLink(
                      key: const ValueKey('discover-clear'),
                      onTap: () => _apply(EventFilters(q: _filters.q, sort: _filters.sort)),
                    ),
                  ],
                ),
              ],
              _InterestChips(
                topic: names.topic(_filters.topic),
                interest: _filters.interest,
                onChanged: (id) => _apply(_filters.copyWith(interest: id)),
              ),
              const SizedBox(height: MoaSpace.s16),
              Expanded(
                child: _calendar
                    ? DiscoverCalendarView(
                        filters: _filters,
                        month: _month,
                        selectedDay: _day,
                        today: widget.today,
                        onMonth: (m) => setState(() {
                          _month = m;
                          _day = null;
                        }),
                        onDay: (d) => setState(() => _day = d),
                      )
                    : _Results(
                        filters: _filters,
                        state: state,
                        onChanged: _apply,
                        onClear: () => _apply(EventFilters(place: _filters.place)),
                      ),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

/// How many people in the person's network match [q] (X3's PEOPLE count);
/// null signed out or when it fails.
final _peopleCountProvider = FutureProvider.autoDispose.family<int?, String>((ref, q) async {
  if (!ref.watch(isAuthenticatedProvider)) return null;
  try {
    final list = await ref.watch(networkApiProvider).list(NetworkQuery(q: q, pageSize: 1));
    return list.total;
  } catch (_) {
    return null;
  }
});

/// A picked topic's interests: "All Development", then each with how many
/// are coming up.
class _InterestChips extends StatelessWidget {
  const _InterestChips({
    required this.topic,
    required this.interest,
    required this.onChanged,
  });

  final Topic? topic;
  final int? interest;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = topic;
    if (t == null || t.interests.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 44,
      child: ListView(
        key: const ValueKey('discover-interest-chips'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          InterestChip(
            key: const ValueKey('interest-chip-all'),
            label: 'All ${t.label}',
            compact: true,
            selected: interest == null,
            onTap: () => onChanged(null),
          ),
          for (final i in t.interests) ...[
            const SizedBox(width: 8),
            InterestChip(
              key: ValueKey('interest-chip-${i.id}'),
              label: i.name,
              glyph: i.emoji,
              compact: true,
              count: i.upcomingEvents,
              topicLabel: t.label,
              selected: interest == i.id,
              onTap: () => onChanged(interest == i.id ? null : i.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({
    required this.filters,
    required this.state,
    required this.onChanged,
    required this.onClear,
  });

  final EventFilters filters;
  final EventSearchState state;
  final ValueChanged<EventFilters> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The skeleton gives way to the results with a cross-fade.
    return FadeSwitch(
      phase: state.isLoading && state.items.isEmpty
          ? ScreenPhase.loading
          : state.error != null && state.items.isEmpty
              ? ScreenPhase.error
              : state.items.isEmpty
                  ? ScreenPhase.empty
                  : ScreenPhase.content,
      child: _results(context, ref),
    );
  }

  Widget _results(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(eventSearchProvider(filters).notifier);
    if (state.isLoading && state.items.isEmpty) return const ListSkeleton();
    if (state.error != null && state.items.isEmpty) {
      return ErrorView(message: state.error, onRetry: notifier.load);
    }
    final narrowed = filters.activeCount > 0 || filters.q.isNotEmpty;
    final where = state.meta?.where ?? DiscoverWhere.unknown;
    // Near, and the server knew where: the list is about that place.
    final near = filters.isNear && where.isPlaced;
    if (state.items.isEmpty) {
      return AppRefresh(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (near && !narrowed)
              DiscoverEmpty(
                key: const ValueKey('discover-events-empty'),
                title: 'Nothing ${nearPhrase(where)} yet',
                message: 'Clubs add new events all the time. See what is on '
                    'everywhere, online events included.',
                actionLabel: 'Show everywhere',
                onAction: () =>
                    onChanged(filters.withPlace(DiscoverPlace.everywhere)),
              )
            else
              DiscoverEmpty(
                key: const ValueKey('discover-events-empty'),
                title: 'No events match',
                message: narrowed
                    ? 'Try another day, a wider distance or fewer filters.'
                    : 'Nothing is listed here yet. Clubs add new events all the time.',
                actionLabel:
                    narrowed ? 'Clear search and filters' : 'Browse clubs',
                onAction: narrowed
                    ? onClear
                    : () => context.push(clubsDirectoryLocation()),
              ),
          ],
        ),
      );
    }

    final count = state.capped
        ? '${formatTotal(state.total, capped: true)} results'
        : (state.total == 1 ? '1 result' : '${formatTotal(state.total)} results');
    askSavedMarks(ref, state.items);
    return AppRefresh(
      onRefresh: notifier.refresh,
      child: ListView(
        key: const ValueKey('discover-events-list'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.paddingOf(context).bottom),
        children: [
          FindEventsMeta(
            count: count,
            countKey: const ValueKey('discover-events-count'),
            sort: EventSortMenu(
              filters: filters,
              onChanged: onChanged,
              child: FindEventsSortLabel(eventSortPhrase(filters)),
            ),
          ),
          const SizedBox(height: 16),
          ...moaRowsWithDividers(context, [
            for (final e in state.items) DiscoverEventRow(key: ValueKey('discover-event-${e.id}'), event: e),
          ]),
          PagedFooter(state: state, onLoadMore: notifier.loadMore),
        ],
      ),
    );
  }
}
