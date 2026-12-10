import 'package:finnet/core/error/either.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/discover/data/models/discover_models.dart';
import 'package:finnet/features/discover/data/repositories/discover_repository_impl.dart';
import 'package:finnet/features/discover/domain/entities/discover_results.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/pages/explore_page.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../topics/topic_fixtures.dart';
import 'discover_fakes.dart';
import 'discover_fixtures.dart';

Future<(FakeDiscoverRepository, List<String>)> _pump(WidgetTester tester, {FakeDiscoverRepository? repo}) async {
  tallScreen(tester);
  final r = repo ?? FakeDiscoverRepository();
  final went = <String>[];
  GoRoute record(String path) => GoRoute(
        path: path,
        builder: (_, s) {
          went.add(s.uri.toString());
          return const Scaffold(body: Text('elsewhere'));
        },
      );
  final router = GoRouter(initialLocation: '/explore', routes: [
    GoRoute(path: '/explore', builder: (_, __) => const Scaffold(body: ExplorePage(today: '2026-12-11'))),
    record('/discover/events'),
    record('/discover/clubs'),
    record('/topics'),
    record('/topics/:slug'),
    record('/events/:id'),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      discoverRepositoryProvider.overrideWithValue(r),
      isAuthenticatedProvider.overrideWithValue(false),
      topicDirectoryProvider.overrideWith((ref) => Stream.value(catalogue)),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await settle(tester);
  return (r, went);
}

void main() {
  testWidgets('this week near the person: rows, the count, the types; a row opens the event', (tester) async {
    final (repo, went) = await _pump(tester);

    final asked = repo.eventCalls.first.$1;
    expect([asked.when, asked.place, asked.category], [EventWhen.thisWeek, DiscoverPlace.near, null]);
    expect(find.text('Hack Night'), findsOneWidget);
    expect(find.text('Design Jam'), findsOneWidget);
    expect(find.byKey(const ValueKey('explore-events-count')), findsOneWidget);
    expect(find.textContaining('2 events'), findsOneWidget);
    // Two rows: no "See all".
    expect(find.byKey(const ValueKey('explore-see-all')), findsNothing);
    // The types the week offers, after All.
    expect(find.byKey(const ValueKey('explore-type-all')), findsOneWidget);
    expect(find.text('Workshop'), findsOneWidget);

    await tester.tap(find.text('Workshop'));
    await settle(tester);
    expect(repo.eventCalls.last.$1.category, 2);
    // The chips stay while one is picked.
    expect(find.text('Talk'), findsOneWidget);

    await tester.tap(find.text('Hack Night'));
    await settle(tester);
    expect(went, ['/events/1']);
  });

  testWidgets('more than five: "See all N events" opens this week in Find events', (tester) async {
    final repo = FakeDiscoverRepository()
      ..onEvents = (_, __) => Either.right(parseEventResults(eventsPage([
            for (var i = 1; i <= 7; i++) eventCard(i, name: 'Event $i'),
          ], total: 12)));
    final (_, went) = await _pump(tester, repo: repo);

    expect(find.text('Event 5'), findsOneWidget);
    expect(find.text('Event 6'), findsNothing);
    final seeAll = find.byKey(const ValueKey('explore-see-all'));
    await tester.ensureVisible(seeAll);
    await settle(tester);
    expect(find.text('See all 12 events'), findsOneWidget);
    await tester.tap(seeAll);
    await settle(tester);
    expect(went.single, startsWith('/discover/events?'));
    expect(Uri.parse(went.single).queryParameters, {'when': 'this_week', 'near': '1'});
  });

  testWidgets('the week strip: today first, dots from the calendar, a day opens its list', (tester) async {
    final repo = FakeDiscoverRepository()
      ..onCalendar = (_, month) => Either.right(CalendarMonth(month: month, days: const {'2026-12-13': 2}));
    final (_, went) = await _pump(tester, repo: repo);

    expect(repo.calendarCalls.map((c) => c.$2).toSet(), {'2026-12'});
    expect(find.bySemanticsLabel('Today'), findsOneWidget);
    expect(find.bySemanticsLabel('Sunday 13 December, has events'), findsOneWidget);
    expect(find.bySemanticsLabel('Monday 14 December'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Sunday 13 December, has events'));
    await settle(tester);
    expect(Uri.parse(went.single).queryParameters, {'from': '2026-12-13', 'to': '2026-12-13'});
  });

  testWidgets('nothing this week: the empty state opens every event', (tester) async {
    final repo = FakeDiscoverRepository()..onEvents = (_, __) => Either.right(parseEventResults(eventsPage([])));
    final (_, went) = await _pump(tester, repo: repo);

    expect(find.byKey(const ValueKey('explore-empty')), findsOneWidget);
    await tester.tap(find.text('Browse all events'));
    await settle(tester);
    expect(went.single, '/discover/events');
  });

  testWidgets('topics as tiles open the topic', (tester) async {
    final (_, went) = await _pump(tester);

    final tile = find.byKey(ValueKey('explore-topic-${catalogue.first.slug}'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await settle(tester);
    expect(went.single, '/topics/${catalogue.first.slug}');
  });

  testWidgets('the calendar button opens the calendar view', (tester) async {
    final (_, went) = await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('explore-calendar')));
    await settle(tester);
    expect(Uri.parse(went.single).queryParameters['view'], 'calendar');
  });
}
