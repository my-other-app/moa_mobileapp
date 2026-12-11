import 'package:dio/dio.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/features/discover/data/saved_search_api.dart';
import 'package:finnet/features/discover/data/device_location.dart';
import 'package:finnet/features/discover/data/place_counts_api.dart';
import 'package:finnet/features/discover/presentation/providers/discover_place_provider.dart';
import 'package:finnet/core/error/either.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/discover/data/models/discover_models.dart';
import 'package:finnet/features/discover/data/repositories/discover_repository_impl.dart';
import 'package:finnet/features/discover/domain/discover_paging.dart';
import 'package:finnet/features/discover/domain/entities/discover_results.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/discover_routes.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:finnet/features/discover/presentation/redesign/location_sheet_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../topics/topic_fixtures.dart';
import 'discover_fakes.dart';
import 'discover_fixtures.dart';

class _Harness {
  _Harness(this.repo, this.router, this.went);
  final FakeDiscoverRepository repo;
  final GoRouter router;
  final List<String> went;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  String location = '/discover/events',
  FakeDiscoverRepository? repo,
  bool signedIn = false,
  SavedSearchApi? savedSearches,
  PlaceCounts placeCounts = const PlaceCounts(),
  DeviceLocation? device,
}) async {
  tallScreen(tester);
  final r = repo ?? FakeDiscoverRepository();
  final went = <String>[];
  final router = GoRouter(initialLocation: location, routes: [
    ...discoverRoutes,
    GoRoute(
      path: '/events/:id',
      builder: (_, s) {
        went.add(s.uri.toString());
        return Scaffold(
            appBar: AppBar(), body: Text('event ${s.pathParameters['id']}'));
      },
    ),
    GoRoute(
      path: '/clubs/:id',
      builder: (_, s) {
        went.add(s.uri.toString());
        return const Scaffold(body: Text('club'));
      },
    ),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      discoverRepositoryProvider.overrideWithValue(r),
      // Signed out unless a test says otherwise: these screens need no one.
      isAuthenticatedProvider.overrideWithValue(signedIn),
      topicDirectoryProvider.overrideWith((ref) => Stream.value(catalogue)),
      if (savedSearches != null) savedSearchApiProvider.overrideWithValue(savedSearches),
      placeCountsProvider.overrideWith((ref) async => placeCounts),
      deviceLocationProvider.overrideWithValue(device ?? _FakeDevice(null)),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await settle(tester);
  return _Harness(r, router, went);
}

class _FakeSavedSearches extends SavedSearchApi {
  _FakeSavedSearches(this.outcome) : super(Dio());
  final SavedSearchOutcome outcome;
  final asked = <EventFilters>[];

  @override
  Future<SavedSearchOutcome> create(EventFilters filters, {DiscoverWhere? where}) async {
    asked.add(filters);
    return outcome;
  }
}

class _FakeDevice implements DeviceLocation {
  _FakeDevice(this.point);
  DiscoverPoint? point;
  int asked = 0;

  @override
  Future<DiscoverPoint?> current() async {
    asked++;
    return point;
  }
}

EventFilters _last(FakeDiscoverRepository repo) => repo.eventCalls.last.$1;

void main() {
  testWidgets('signed out: the events, counted; a row opens the event',
      (tester) async {
    final h = await _pump(tester);

    expect(find.text('Hack Night'), findsOneWidget);
    expect(find.text('Design Jam'), findsOneWidget);
    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('discover-events-count')))
            .data,
        '2 results');
    // Everywhere, from the first page.
    expect(h.repo.eventCalls.single.$1, EventFilters.none);
    expect(h.repo.eventCalls.single.$2, const PageRequest.first());

    await tester.tap(find.byKey(const ValueKey('discover-event-1')));
    await settle(tester);
    expect(h.went, ['/events/1']);
  });

  testWidgets('filters from the address are chips; a chip takes itself off',
      (tester) async {
    final h = await _pump(tester,
        location:
            '/discover/events?when=this_week&price=free&topic=development&interest=6');

    final first = _last(h.repo);
    expect([first.when, first.price, first.topic, first.interest],
        [EventWhen.thisWeek, EventPrice.free, 'development', 6]);
    expect(find.byKey(const ValueKey('filter-chip-when')), findsOneWidget);
    expect(find.text('This week'), findsWidgets);
    expect(find.text('Development'), findsWidgets);
    // The topic's interests, with the chosen one on.
    expect(
        find.byKey(const ValueKey('discover-interest-chips')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter-chip-price')));
    await settle(tester);

    final next = _last(h.repo);
    expect(next.price, isNull);
    expect(next.when, EventWhen.thisWeek);
    expect(find.byKey(const ValueKey('filter-chip-price')), findsNothing);

    // Removing the topic takes its interest with it.
    await tester.tap(find.byKey(const ValueKey('filter-chip-topic')));
    await settle(tester);
    expect([_last(h.repo).topic, _last(h.repo).interest], [null, null]);
  });

  testWidgets('the sheet edits a draft; Show results applies it',
      (tester) async {
    final h = await _pump(tester);

    await tester.tap(find.byKey(const ValueKey('discover-filters')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('sheet-price-free')));
    await tester.tap(find.byKey(const ValueKey('sheet-format-online')));
    await tester.tap(find.byKey(const ValueKey('sheet-when-thisWeekend')));
    await settle(tester);
    // The sheet counts the draft (X4 "SHOW N EVENTS"); the list itself is
    // untouched until it is applied.
    expect(h.repo.eventCalls.last.$1.format, EventFormat.online);
    expect(find.byKey(const ValueKey('filter-chip-format')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('sheet-apply')));
    await settle(tester);

    final f = _last(h.repo);
    expect([f.price, f.format, f.when],
        [EventPrice.free, EventFormat.online, EventWhen.thisWeekend]);
    // The filters button carries a dot.
    expect(find.bySemanticsLabel('Filters, some on'), findsOneWidget);
    expect(find.byKey(const ValueKey('filter-chip-format')), findsOneWidget);
  });

  testWidgets('closing the sheet changes nothing', (tester) async {
    final h = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('discover-filters')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('sheet-price-paid')));
    await tester.tapAt(const Offset(10, 10)); // the scrim
    await settle(tester);
    expect(find.byKey(const ValueKey('filter-chip-price')), findsNothing);
    expect(find.bySemanticsLabel('Filters, some on'), findsNothing);
  });

  testWidgets('back from an event finds the filters as they were',
      (tester) async {
    final h = await _pump(tester, location: '/discover/events?price=paid');
    await tester.enterText(
        find.byKey(const ValueKey('discover-search')), 'robots');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await settle(tester);
    final calls = h.repo.eventCalls.length;
    expect(_last(h.repo).q, 'robots');

    await tester.tap(find.byKey(const ValueKey('discover-event-1')));
    await settle(tester);
    expect(find.text('event 1'), findsOneWidget);

    h.router.pop();
    await settle(tester);

    expect(find.byKey(const ValueKey('filter-chip-price')), findsOneWidget);
    expect(find.text('robots'), findsOneWidget);
    // The list was kept, not asked for again.
    expect(h.repo.eventCalls, hasLength(calls));
  });

  testWidgets('the order: relevance only with words, distance only near',
      (tester) async {
    final h = await _pump(tester);
    await tester.tap(find.byKey(const ValueKey('discover-sort')));
    await settle(tester);

    expect(find.byKey(const ValueKey('discover-sort-relevance')), findsNothing);
    final distance = tester
        .widget<InkWell>(find.byKey(const ValueKey('discover-sort-distance')));
    expect(distance.onTap, isNull);

    await tester.tap(find.byKey(const ValueKey('discover-sort-popular')));
    await settle(tester);
    expect(_last(h.repo).sort, EventSort.popular);
  });

  testWidgets('near is by connection: the server names the city',
      (tester) async {
    final h = await _pump(tester);
    // Everywhere: no place chip (X3).
    expect(find.byKey(const ValueKey('discover-where')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('discover-filters')));
    await settle(tester);
    // Everywhere: the slider sits on its last stop, the region.
    final slider = find.byKey(const ValueKey('filter-distance-slider'));
    await tester.ensureVisible(slider);
    await tester.pump();
    // The 25 km stop (Figma: 144 of 361 px along).
    final box = tester.getRect(slider);
    await tester.tapAt(Offset(box.left + box.width * 144 / 361, box.center.dy));
    await settle(tester);
    expect(find.text('Within 25 km of Thiruvananthapuram'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('sheet-apply')));
    await settle(tester);

    final f = _last(h.repo);
    expect(f.place, DiscoverPlace.near);
    expect(f.eventsQuery()['radius_km'], 25);
    expect(find.text('Thiruvananthapuram'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('discover-where')));
    await settle(tester);
    expect(find.byWidgetPredicate((w) => w is LocationOptionRow && w.option.selected && w.option.title == 'Thiruvananthapuram'), findsOneWidget);
  });

  testWidgets("near, but the server couldn't place anyone: not called near",
      (tester) async {
    // Without a place the server drops the radius: the list is everything.
    final repo = FakeDiscoverRepository()
      ..onEvents = (_, __) => Either.right(parseEventResults(eventsPage([
            eventCard(1, name: 'Hack Night'),
            eventCard(2, name: 'Design Jam'),
          ], where: whereNowhere)));
    await _pump(tester, repo: repo, location: '/discover/events?near=1');

    expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('discover-events-count')))
            .data,
        '2 results');
    expect(find.text('Near you'), findsNothing);
    expect(find.byKey(const ValueKey('discover-where')), findsNothing);
  });

  testWidgets('nothing near the place: says where, and offers everywhere',
      (tester) async {
    final repo = FakeDiscoverRepository()
      ..onEvents = (f, __) => Either.right(parseEventResults(eventsPage(
          f.isNear
              ? const []
              : [eventCard(3, name: 'Rust Webinar', online: true)],
          where: {...whereTvm, 'city': 'Mumbai'})));
    final h =
        await _pump(tester, repo: repo, location: '/discover/events?near=1');

    expect(find.text('NOTHING NEAR MUMBAI YET'), findsOneWidget);
    await tester.tap(find.text('Show everywhere'));
    await settle(tester);

    expect(_last(h.repo).place, DiscoverPlace.everywhere);
    expect(find.text('Rust Webinar'), findsOneWidget);
  });

  testWidgets('a city picked in Find events: the list is near it',
      (tester) async {
    final h = await _pump(tester, location: '/discover/events?near=1');
    // The chip names the city alone (X5).
    expect(find.text('Thiruvananthapuram'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('discover-where')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('discover-where-city-kochi')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('discover-where-done')));
    await settle(tester);

    expect(_last(h.repo).place, DiscoverPlace.near);
    expect(h.repo.eventAts.last, (lat: 9.982, lng: 76.3));
    expect(find.text('Kochi'), findsOneWidget);
  });

  testWidgets('nothing matches (X5): the ways to widen it, counted; a tap widens',
      (tester) async {
    final repo = FakeDiscoverRepository()
      ..onEvents = (f, __) => Either.right(parseEventResults(eventsPage(
          f.price != null
              ? const []
              : f.q.isEmpty
                  ? [eventCard(1, name: 'Hack Night'), eventCard(2, name: 'Design Jam')]
                  : [eventCard(1, name: 'Hack Night')])));
    final h = await _pump(tester,
        repo: repo, location: '/discover/events?q=robotics%20hackathon&price=paid');

    expect(find.byKey(const ValueKey('discover-no-results')), findsOneWidget);
    expect(find.text('NOTHING MATCHES YET'), findsOneWidget);
    expect(find.text('No robotics hackathons that are paid. Try widening one of these:'), findsOneWidget);
    // No toggle and no Clear link here.
    expect(find.text('EVENTS'), findsNothing);
    expect(find.byKey(const ValueKey('discover-clear')), findsNothing);
    expect(find.text('Any price'), findsOneWidget);
    expect(find.text('1 event'), findsOneWidget);
    // Close matches: the words alone.
    expect(find.text('MEANWHILE, CLOSE MATCHES'), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-close-1')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('discover-relax-price')));
    await settle(tester);
    expect(_last(h.repo).price, isNull);
    expect(_last(h.repo).q, 'robotics hackathon');
    expect(find.byKey(const ValueKey('discover-no-results')), findsNothing);
  });

  testWidgets('nothing matches: notify me asks a signed-out person to sign in; '
      'a server without alerts says coming soon', (tester) async {
    final repo = FakeDiscoverRepository()
      ..onEvents = (f, __) => Either.right(parseEventResults(eventsPage(const [])));
    final api = _FakeSavedSearches(SavedSearchOutcome.comingSoon);
    await _pump(tester, repo: repo, location: '/discover/events?price=free', signedIn: true, savedSearches: api);

    // Widening finds nothing either: no rows, another sentence.
    expect(find.byKey(const ValueKey('discover-relax-price')), findsNothing);
    expect(find.text('No events that are free. Try other words, or come back soon.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('discover-notify')));
    await settle(tester);
    expect(api.asked.single.price, EventPrice.free);
    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('nothing matches: the server\'s relax counts are used, not one search each (D3)',
      (tester) async {
    final repo = FakeDiscoverRepository()
      ..onEvents = (f, __) => Either.right(parseEventResults({
            ...eventsPage(const []),
            if (f.price != null)
              'relax': [
                {'drop': 'q', 'total': 9, 'total_capped': false},
                {'drop': 'price', 'total': 4, 'total_capped': false},
              ],
          }));
    await _pump(tester, repo: repo, location: '/discover/events?q=zzz&price=free');

    expect(find.descendant(of: find.byKey(const ValueKey('discover-relax-price')), matching: find.text('4 events')),
        findsOneWidget);
    // Only the search itself and the close matches (the words alone) were asked.
    expect(repo.eventCalls.where((c) => c.$1.price == null && c.$1.q.isEmpty), isEmpty);
  });

  test('a saved search: topics, filters and the place when near; none without a topic or place', () {
    const where = DiscoverWhere(city: 'Kochi', region: 'Kerala', lat: 9.98, lng: 76.3, source: WhereSource.picked);
    expect(SavedSearchApi.body(const EventFilters(q: 'ai'), where: where), isNull);
    expect(
        SavedSearchApi.body(
            const EventFilters(q: 'ai', topic: 'development', moreTopics: ['design'], price: EventPrice.free),
            where: where),
        {'q': 'ai', 'topics': ['development', 'design'], 'price': 'free'});
    expect(
        SavedSearchApi.body(const EventFilters(place: DiscoverPlace.near, radiusKm: 5, when: EventWhen.today),
            where: where),
        {'when': 'today', 'lat': 9.98, 'lng': 76.3, 'radius_km': 5, 'place': 'Kochi'});
  });

  testWidgets('typing (X2): suggestions, top events and clubs; the words search; Cancel puts back',
      (tester) async {
    final h = await _pump(tester, location: '/discover/events?q=design');
    await tester.enterText(
        find.descendant(of: find.byKey(const ValueKey('discover-search')), matching: find.byType(EditableText)),
        'hack');
    await settle(tester, 10);

    expect(find.byKey(const ValueKey('discover-typeahead')), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-cancel')), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-back')), findsNothing);
    // The words with their count, a club's name, event names.
    expect(find.text('2 events'), findsOneWidget);
    expect(find.text('Club'), findsOneWidget);
    expect(find.text('Event'), findsNWidgets(2));
    expect(find.text('TOP EVENTS'), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-top-1')), findsOneWidget);
    expect(find.text('CLUBS'), findsOneWidget);
    expect(find.byKey(const ValueKey('discover-ahead-club-1')), findsOneWidget);
    expect(_last(h.repo).q, 'hack');

    // Cancel: the search as it was.
    await tester.tap(find.byKey(const ValueKey('discover-cancel')));
    await settle(tester);
    expect(find.byKey(const ValueKey('discover-typeahead')), findsNothing);
    expect(find.text('design'), findsOneWidget);

    // Typing again, then the words row searches for them.
    await tester.tap(find.byKey(const ValueKey('discover-search')));
    await tester.enterText(
        find.descendant(of: find.byKey(const ValueKey('discover-search')), matching: find.byType(EditableText)),
        'jam');
    await settle(tester, 10);
    await tester.tap(find.byKey(const ValueKey('discover-suggestion-0')));
    await settle(tester);
    expect(find.byKey(const ValueKey('discover-typeahead')), findsNothing);
    expect(find.byKey(const ValueKey('discover-events-count')), findsOneWidget);
    expect(_last(h.repo).q, 'jam');
  });

  testWidgets('the place sheet (X9): Online only, then Done, lists online events everywhere',
      (tester) async {
    final h = await _pump(tester, location: '/discover/events?near=1');
    await tester.tap(find.byKey(const ValueKey('discover-where')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('discover-where-online')));
    await tester.pump();
    // Nothing changes before Done.
    expect(_last(h.repo).format, isNull);
    await tester.tap(find.byKey(const ValueKey('discover-where-done')));
    await settle(tester);
    expect(_last(h.repo).format, EventFormat.online);
    expect(_last(h.repo).place, DiscoverPlace.everywhere);
  });

  testWidgets('the place sheet (X9): each city and online with its count (D2)', (tester) async {
    await _pump(tester,
        location: '/discover/events?near=1',
        placeCounts: const PlaceCounts(cities: {
          'kochi': (upcoming: 57, capped: false),
          'kozhikode': (upcoming: 1000, capped: true),
        }, online: (upcoming: 31, capped: false)));
    await tester.tap(find.byKey(const ValueKey('discover-where')));
    await settle(tester);
    Finder detail(String id, String text) =>
        find.descendant(of: find.byKey(ValueKey('discover-where-$id')), matching: find.text(text));
    expect(detail('city-kochi', '57 events'), findsOneWidget);
    expect(detail('city-kozhikode', '1,000+ events'), findsOneWidget);
    expect(detail('online', '31 events'), findsOneWidget);
    // Not counted: what the row is.
    expect(detail('city-thrissur', 'Kerala'), findsOneWidget);
  });

  testWidgets('the place sheet (X9): my current location asks the phone on the tap; '
      'refused, the connection guesses again', (tester) async {
    final phone = _FakeDevice((lat: 9.99, lng: 76.31));
    final h = await _pump(tester, location: '/discover/events?near=1', device: phone);
    expect(phone.asked, 0);
    await tester.tap(find.byKey(const ValueKey('discover-where')));
    await settle(tester);
    expect(phone.asked, 0);
    await tester.tap(find.byKey(const ValueKey('discover-where-current')));
    await settle(tester);
    expect(phone.asked, 1);
    expect(_last(h.repo).place, DiscoverPlace.near);
    final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
    final kept = container.read(discoverPlaceProvider).place!;
    expect((kept.city, kept.source, kept.lat), ('Kochi', WhereSource.browser, 9.99));

    phone.point = null;
    await tester.tap(find.byKey(const ValueKey('discover-where')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('discover-where-current')));
    await settle(tester);
    expect(phone.asked, 2);
    expect(container.read(discoverPlaceProvider).place?.source, WhereSource.ip);
  });

  testWidgets('offline with nothing saved: an error and a retry',
      (tester) async {
    final repo = FakeDiscoverRepository()
      ..onEvents = (_, __) => Either.left(offline);
    await _pump(tester, repo: repo);

    expect(find.text('Try Again'), findsOneWidget);
    repo.onEvents = (_, __) => Either.right(
        parseEventResults(eventsPage([eventCard(1, name: 'Back')])));
    await tester.tap(find.text('Try Again'));
    await settle(tester);
    expect(find.text('Back'), findsOneWidget);
  });

  testWidgets('the next page follows the cursor as the list scrolls',
      (tester) async {
    final repo = FakeDiscoverRepository()
      ..onEvents = (_, page) => Either.right(parseEventResults(page.isFirst
          ? eventsPage([eventCard(1)], total: 2, nextCursor: 'c1')
          : eventsPage([eventCard(2, name: 'Second page')], total: 2)));
    await _pump(tester, repo: repo);

    expect(repo.eventCalls.map((c) => c.$2),
        [const PageRequest.first(), const PageRequest.after('c1')]);
    expect(find.text('Second page'), findsOneWidget);
  });

  group('the calendar', () {
    FakeDiscoverRepository busy() => FakeDiscoverRepository()
      ..onCalendar = (_, month) => Either.right(CalendarMonth(
            month: month,
            days: month == '2030-10'
                ? const {'2030-10-24': 2, '2030-10-25': 1}
                : const {},
          ));

    testWidgets('dots on busy days; the first busy day lists its events',
        (tester) async {
      final h = await _pump(tester,
          repo: busy(),
          location: '/discover/events?view=calendar&month=2030-10&price=free');

      expect(find.byKey(const ValueKey('discover-calendar')), findsOneWidget);
      expect(h.repo.calendarCalls.single.$2, '2030-10');
      expect(h.repo.calendarCalls.single.$1.price, EventPrice.free);
      expect(find.byKey(const ValueKey('calendar-dot-2030-10-24')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('calendar-dot-2030-10-25')),
          findsOneWidget);
      expect(
          find.byKey(const ValueKey('calendar-dot-2030-10-26')), findsNothing);

      final day = h.repo.eventCalls.last.$1;
      expect([day.from, day.to, day.price],
          ['2030-10-24', '2030-10-24', EventPrice.free]);
      expect(find.text('2 events'), findsOneWidget);
    });

    testWidgets('a tapped day lists that day; the arrows change month',
        (tester) async {
      final h = await _pump(tester,
          repo: busy(),
          location: '/discover/events?view=calendar&month=2030-10');

      await tester.tap(find.byKey(const ValueKey('calendar-day-2030-10-25')));
      await settle(tester);
      expect(h.repo.eventCalls.last.$1.from, '2030-10-25');

      await tester.tap(find.byKey(const ValueKey('calendar-next')));
      await settle(tester);
      expect(h.repo.calendarCalls.last.$2, '2030-11');
      expect(find.text('NOTHING ON IN NOVEMBER'), findsOneWidget);
    });

    testWidgets('view=calendar opens the calendar, titled Calendar',
        (tester) async {
      final h = await _pump(tester,
          repo: busy(), location: '/discover/events?view=calendar');
      expect(find.byKey(const ValueKey('discover-calendar')), findsOneWidget);
      expect(tester.widget<MoaAppBar>(find.byType(MoaAppBar)).title, 'Calendar');
      expect(h.repo.calendarCalls, isNotEmpty);
    });
  });
}
