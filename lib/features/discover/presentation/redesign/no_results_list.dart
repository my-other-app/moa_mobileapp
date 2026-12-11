import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/discover/data/saved_search_api.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/domain/relax_filters.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/redesign/discover_event_row.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/discover/presentation/redesign/no_results_view.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/discover/presentation/widgets/filter_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The search the close matches come from: the words alone (everywhere),
/// or without the words when that is what was asked.
EventFilters closeMatchFilters(EventFilters f) {
  f = f.normalized();
  final words = EventFilters(q: f.q).normalized();
  if (f.q.isNotEmpty && words != f) return words;
  return const EventFilters();
}

/// Find events when nothing matched (X5): what was asked, the ways to widen
/// it with their counts (a way that finds nothing too is left out), notify
/// me, and a few close matches.
class NoResultsList extends ConsumerStatefulWidget {
  const NoResultsList({
    super.key,
    required this.filters,
    required this.names,
    required this.where,
    required this.onChanged,
    this.today,
  });

  final EventFilters filters;
  final FilterNames names;
  final DiscoverWhere where;
  final ValueChanged<EventFilters> onChanged;
  final String? today;

  @override
  ConsumerState<NoResultsList> createState() => _NoResultsListState();
}

class _NoResultsListState extends ConsumerState<NoResultsList> {
  bool _asking = false;

  Future<void> _notify() async {
    if (!ref.read(isAuthenticatedProvider)) {
      startSignIn(context, ref);
      return;
    }
    setState(() => _asking = true);
    String text;
    try {
      final outcome = await ref.read(savedSearchApiProvider).create(widget.filters, where: widget.where);
      text = switch (outcome) {
        SavedSearchOutcome.saved => "Saved. We'll tell you when one is posted.",
        SavedSearchOutcome.comingSoon => 'Coming soon',
        SavedSearchOutcome.needsTopicOrPlace => 'Pick a topic or a place first, then we can tell you.',
        SavedSearchOutcome.tooMany => 'You can save up to 10 searches. Delete one first.',
      };
    } catch (_) {
      text = 'Could not save that. Try again.';
    }
    if (!mounted) return;
    setState(() => _asking = false);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.filters;
    final topic = widget.names.topic(f.topic);
    final all = relaxations(f, topicLabel: topic?.label, region: widget.where.region, today: widget.today);
    // The server counts most of them with the empty answer (`relax`,
    // batch 22 D3); the rest (and all of them, from an older server) are
    // asked one search each.
    final sent = ref.watch(eventSearchProvider(f).select((s) => s.meta?.relax));
    final relaxes = <NoResultsRelax>[];
    for (final r in all) {
      final counted = r.drop == null ? null : sent?[r.drop];
      String? count;
      if (counted != null) {
        if (counted.total == 0) continue;
        count = _eventsWord(counted.total, capped: counted.capped);
      } else {
        final s = ref.watch(eventSearchProvider(r.filters));
        final known = !s.isLoading && s.error == null;
        if (known && s.items.isEmpty) continue;
        count = known ? _events(s) : null;
      }
      relaxes.add(NoResultsRelax(
        key: ValueKey('discover-relax-${r.id}'),
        label: r.label,
        count: count,
        onTap: () => widget.onChanged(r.filters),
      ));
    }
    final body = noResultsSentence(
          f,
          city: widget.where.isPlaced ? widget.where.city : null,
          category: f.category == null ? null : widget.names.category(f.category),
          today: widget.today,
        ) +
        (relaxes.isEmpty ? ' Try other words, or come back soon.' : ' Try widening one of these:');

    final close = ref.watch(eventSearchProvider(closeMatchFilters(f)));
    final matches = close.items.take(3).toList();
    askSavedMarks(ref, matches);

    return ListView(
      key: const ValueKey('discover-no-results'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.paddingOf(context).bottom),
      children: [
        NoResultsBlock(
          key: const ValueKey('discover-events-empty'),
          body: body,
          relaxes: relaxes,
          notifyKey: const ValueKey('discover-notify'),
          onNotify: _asking ? null : _notify,
        ),
        if (matches.isNotEmpty) ...[
          const SizedBox(height: MoaSpace.s20),
          const DiscoverKicker('MEANWHILE, CLOSE MATCHES'),
          const SizedBox(height: MoaSpace.s16),
          ...moaRowsWithDividers(context, [
            for (final e in matches) DiscoverEventRow(key: ValueKey('discover-close-${e.id}'), event: e),
          ]),
        ],
      ],
    );
  }
}

String _events(EventSearchState s) => _eventsWord(s.total, capped: s.capped);

String _eventsWord(int total, {bool capped = false}) {
  if (capped) return '${formatTotal(total, capped: true)} events';
  return total == 1 ? '1 event' : '${formatTotal(total)} events';
}
