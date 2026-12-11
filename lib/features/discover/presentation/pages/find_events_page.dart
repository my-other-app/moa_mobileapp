import 'dart:async';

import 'package:flutter/material.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/discover/presentation/redesign/discover_event_row.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/discover/presentation/redesign/no_results_list.dart';
import 'package:finnet/features/discover/presentation/redesign/typeahead_list.dart';
import 'package:finnet/features/discover/presentation/redesign/typeahead_view.dart';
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
  factory FindEventsPage.fromParams(Map<String, String> params, {Key? key}) => FindEventsPage(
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
  late String _month = widget.month ?? monthOf(_filters.days?.from ?? widget.today ?? istDay());
  String? _day;
  late final TextEditingController _search = TextEditingController(text: _filters.q);

  /// X2: while the field has focus and holds new words, the screen
  /// suggests; [_ahead] is the words, settled for a moment.
  final _searchFocus = FocusNode();
  final _fieldKey = GlobalKey();
  String _ahead = '';
  Timer? _settle;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_typed);
    _search.addListener(_typed);
  }

  void _typed() {
    _settle?.cancel();
    final words = _search.text.trim();
    if (words.isEmpty || !_searchFocus.hasFocus) {
      if (_ahead.isNotEmpty) setState(() => _ahead = '');
      return;
    }
    _settle = Timer(const Duration(milliseconds: 250), () {
      if (mounted && words != _ahead) setState(() => _ahead = words);
    });
  }

  bool get _typing =>
      !_calendar && _searchFocus.hasFocus && _ahead.isNotEmpty && _search.text.trim() != _filters.q;

  void _cancelTyping() {
    _search.text = _filters.q;
    _searchFocus.unfocus();
    setState(() => _ahead = '');
  }

  @override
  void dispose() {
    _settle?.cancel();
    _searchFocus.dispose();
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
    final where = meta?.where ?? ref.watch(discoverPlaceProvider).place ?? DiscoverWhere.unknown;
    // Without a place the server drops the radius: near is everything, and
    // the chip says so.
    final unplaced = meta != null && !meta.where.isPlaced;
    final names = FilterNames(topics: topics, categories: meta?.categories ?? const []);
    final q = _filters.q;
    // The words' matches in the other two lists, counted (X3's toggle).
    final clubs = q.isEmpty ? null : ref.watch(clubSearchProvider(ClubFilters(q: q)));
    final people = q.isEmpty ? null : ref.watch(_peopleCountProvider(q)).valueOrNull;
    String tab(String label, int? n) => n == null ? label : '$label · ${formatCount(n)}';
    final near = _filters.isNear && !unplaced;
    final keys = _filters.activeKeys;
    // X5: a search that found nothing drops the toggle and the Clear link,
    // and sits 20 apart.
    final noResults = !_calendar && isNoResults(_filters, state);
    final gap = noResults ? MoaSpace.s20 : MoaSpace.s16;

    // One field, kept (and its focus) as the head changes around it.
    final field = KeyedSubtree(
      key: const ValueKey('discover-search'),
      child: MoaSearchField(
        key: _fieldKey,
        controller: _search,
        focusNode: _searchFocus,
        autofocus: widget.focusSearch,
        maxLength: maxSearchLength,
        hint: 'Search events, clubs, people…',
        onSubmitted: (q) => _apply(_filters.copyWith(q: q)),
      ),
    );

    if (_typing) {
      return MoaThemeScope(
        child: Builder(builder: (context) {
          return Scaffold(
            backgroundColor: context.moa.bg,
            body: SafeArea(
              bottom: false,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: MoaSpace.s8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
                  child: TypeaheadSearchRow(
                      search: field, onCancel: _cancelTyping, cancelKey: const ValueKey('discover-cancel')),
                ),
                const SizedBox(height: MoaSpace.s20),
                Expanded(
                  child: TypeaheadList(
                    filters: _filters.copyWith(q: _ahead),
                    onWords: (words) {
                      _searchFocus.unfocus();
                      _apply(_filters.copyWith(q: words));
                      setState(() => _ahead = '');
                    },
                  ),
                ),
              ]),
            ),
          );
        }),
      );
    }

    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        return Scaffold(
          backgroundColor: c.bg,
          body: SafeArea(
            bottom: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_calendar)
                MoaAppBar(
                  title: 'Calendar',
                  action: MoaIcons.slidersHorizontal,
                  actionLabel: _filters.activeCount > 0 ? 'Filters, some on' : 'Filters',
                  actionKey: const ValueKey('discover-filters'),
                  onAction: () => _openSheet(names, where),
                ),
              const SizedBox(height: MoaSpace.s8),
              if (!_calendar)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
                  child: FindEventsSearchRow(
                    backKey: const ValueKey('discover-back'),
                    filtersKey: const ValueKey('discover-filters'),
                    onBack: () => Navigator.of(context).maybePop(),
                    onFilters: () => _openSheet(names, where),
                    filtersOn: _filters.activeCount > 0,
                    search: field,
                  ),
                ),
              if (!_calendar && !noResults) ...[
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
                SizedBox(height: gap),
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
                        online: _filters.format == EventFormat.online,
                        onOnline: () => _apply(
                            _filters.withPlace(DiscoverPlace.everywhere).copyWith(format: EventFormat.online)),
                      ),
                    for (final key in keys)
                      MoaChip(
                        key: ValueKey('filter-chip-${key.name}'),
                        label: eventFilterLabel(_filters, names, key),
                        selected: true,
                        onTap: () => _apply(_filters.without(key)),
                      ),
                    if (!noResults)
                      MoaClearLink(
                        key: const ValueKey('discover-clear'),
                        onTap: () => _apply(EventFilters(q: _filters.q, sort: _filters.sort)),
                      ),
                  ],
                ),
              ],
              _InterestChips(
                // A topic's interests only when it is the one picked.
                topic: _filters.moreTopics.isEmpty ? names.topic(_filters.topic) : null,
                interest: _filters.interest,
                onChanged: (id) => _apply(_filters.copyWith(interest: id)),
              ),
              if (!_calendar || near || keys.isNotEmpty) SizedBox(height: gap),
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
                        names: names,
                        state: state,
                        onChanged: _apply,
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

/// Nothing found for a search with words or filters (X5's layout).
bool isNoResults(EventFilters filters, EventSearchState state) =>
    !state.isLoading &&
    state.error == null &&
    state.items.isEmpty &&
    (filters.activeCount > 0 || filters.q.isNotEmpty);

class _Results extends ConsumerWidget {
  const _Results({
    required this.filters,
    required this.names,
    required this.state,
    required this.onChanged,
  });

  final EventFilters filters;
  final FilterNames names;
  final EventSearchState state;
  final ValueChanged<EventFilters> onChanged;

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
    if (state.items.isEmpty && narrowed) {
      return AppRefresh(
        onRefresh: notifier.refresh,
        child: NoResultsList(filters: filters, names: names, where: where, onChanged: onChanged),
      );
    }
    if (state.items.isEmpty) {
      return AppRefresh(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (near)
              DiscoverEmpty(
                key: const ValueKey('discover-events-empty'),
                title: 'Nothing ${nearPhrase(where)} yet',
                message: 'Clubs add new events all the time. See what is on '
                    'everywhere, online events included.',
                actionLabel: 'Show everywhere',
                onAction: () => onChanged(filters.withPlace(DiscoverPlace.everywhere)),
              )
            else
              DiscoverEmpty(
                key: const ValueKey('discover-events-empty'),
                title: 'No events yet',
                message: 'Nothing is listed here yet. Clubs add new events all the time.',
                actionLabel: 'Browse clubs',
                onAction: () => context.push(clubsDirectoryLocation()),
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
