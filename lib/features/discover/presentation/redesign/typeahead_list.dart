import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/clubs/data/club_list_actions.dart';
import 'package:finnet/features/discover/domain/entities/discover_club.dart';
import 'package:finnet/features/discover/domain/entities/discover_event.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/discover/presentation/pages/clubs_directory_page.dart' show clubMetaLine;
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/redesign/discover_event_row.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/discover/presentation/redesign/no_results_view.dart';
import 'package:finnet/features/discover/presentation/redesign/typeahead_view.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/shared/utils/image_url.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One typeahead suggestion: the words themselves, a club or an event.
sealed class Suggestion {
  const Suggestion(this.text);
  final String text;
}

class WordsSuggestion extends Suggestion {
  const WordsSuggestion(super.text, this.count);
  final String? count;
}

class ClubSuggestion extends Suggestion {
  ClubSuggestion(this.club) : super(club.name);
  final DiscoverClub club;
}

class EventSuggestion extends Suggestion {
  EventSuggestion(this.event) : super(event.name);
  final DiscoverEvent event;
}

/// X2's four rows: the words with how many events they find, then a club's
/// name and event names, then more of either up to [max]. There is no
/// suggest API: these come from the two searches the typed words make.
List<Suggestion> typeaheadSuggestions(String words, String? count, List<DiscoverClub> clubs,
    List<DiscoverEvent> events, {int max = 4}) {
  final out = <Suggestion>[WordsSuggestion(words, count)];
  final seen = {words.trim().toLowerCase()};
  bool fresh(String name) => seen.add(name.trim().toLowerCase());
  final cs = [for (final c in clubs) if (fresh(c.name)) ClubSuggestion(c)];
  final es = [for (final e in events) if (fresh(e.name)) EventSuggestion(e)];
  out
    ..addAll(cs.take(1))
    ..addAll(es.take(2));
  for (final s in [...cs.skip(1), ...es.skip(2)]) {
    if (out.length >= max) break;
    out.add(s);
  }
  return out.take(max).toList();
}

/// Find events while the search is typed in (X2): suggestions, TOP EVENTS
/// (2 rows), CLUBS (2 rows, with Follow). [filters] are the screen's, with
/// the typed words; [onWords] searches for them.
class TypeaheadList extends ConsumerStatefulWidget {
  const TypeaheadList({super.key, required this.filters, required this.onWords});

  final EventFilters filters;
  final ValueChanged<String> onWords;

  @override
  ConsumerState<TypeaheadList> createState() => _TypeaheadListState();
}

class _TypeaheadListState extends ConsumerState<TypeaheadList> {
  final _followed = <int, bool>{};

  Future<void> _follow(int id, bool now) async {
    if (!ref.read(isAuthenticatedProvider)) {
      startSignIn(context, ref);
      return;
    }
    final next = !now;
    setState(() => _followed[id] = next);
    try {
      await ref.read(clubListActionsProvider).setFollowing(id, follow: next);
      ref.invalidate(followedClubsProvider);
    } catch (_) {
      if (!mounted) return;
      setState(() => _followed[id] = now);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          content: Text(next ? 'Could not follow the club. Try again.' : 'Could not unfollow the club. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.filters.q;
    final events = ref.watch(eventSearchProvider(widget.filters));
    final clubs = ref.watch(clubSearchProvider(ClubFilters(q: q)));
    final signedIn = ref.watch(isAuthenticatedProvider);
    final followed = signedIn
        ? {for (final c in ref.watch(followedClubsProvider).valueOrNull ?? const []) c.id}
        : const <int>{};
    final count = events.isLoading
        ? null
        : events.capped
            ? '${formatTotal(events.total, capped: true)} events'
            : (events.total == 1 ? '1 event' : '${formatTotal(events.total)} events');
    final suggestions = typeaheadSuggestions(q, count, clubs.items, events.items);
    final top = events.items.take(2).toList();
    final clubRows = clubs.items.take(2).toList();
    askSavedMarks(ref, top);

    return ListView(
      key: const ValueKey('discover-typeahead'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.paddingOf(context).bottom),
      children: [
        for (final (i, s) in suggestions.indexed)
          TypeaheadSuggestion(
            key: ValueKey('discover-suggestion-$i'),
            text: s.text,
            query: q,
            kind: switch (s) {
              WordsSuggestion(:final count) => count,
              ClubSuggestion() => 'Club',
              EventSuggestion() => 'Event',
            },
            onTap: () => switch (s) {
              WordsSuggestion() => widget.onWords(s.text),
              ClubSuggestion(:final club) =>
                openDiscoverClub(context, id: club.id, slug: club.slug, name: club.name),
              EventSuggestion(:final event) => openDiscoverEvent(context, event.id),
            },
          ),
        if (top.isNotEmpty) ...[
          const SizedBox(height: MoaSpace.s20),
          const DiscoverKicker('TOP EVENTS'),
          const SizedBox(height: MoaSpace.s16),
          ...moaRowsWithDividers(context, [
            for (final e in top) DiscoverEventRow(key: ValueKey('discover-top-${e.id}'), event: e),
          ]),
        ],
        if (clubRows.isNotEmpty) ...[
          const SizedBox(height: MoaSpace.s20),
          const DiscoverKicker('CLUBS'),
          const SizedBox(height: MoaSpace.s12),
          for (final (i, c) in clubRows.indexed) ...[
            if (i > 0) const SizedBox(height: MoaSpace.s12),
            Builder(builder: (context) {
              final following = _followed[c.id] ?? c.isFollowing ?? followed.contains(c.id);
              final logo = imageUrlFrom(c.logo);
              return MoaClubRow(
                key: ValueKey('discover-ahead-club-${c.id}'),
                followKey: ValueKey('discover-ahead-follow-${c.id}'),
                name: c.name,
                meta: clubMetaLine(c.interests.firstOrNull ?? c.topics.firstOrNull?.name ?? 'Club', c.followers),
                logo: logo == null ? null : NetworkImage(logo),
                following: following,
                vertical: 0,
                onOpen: () => openDiscoverClub(context, id: c.id, slug: c.slug, name: c.name),
                onFollow: () => _follow(c.id, following),
              );
            }),
          ],
        ],
      ],
    );
  }
}
