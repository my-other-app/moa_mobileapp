import 'dart:async';

import 'package:finnet/core/error/either.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/discover/data/device_location.dart';
import 'package:finnet/features/discover/data/models/discover_models.dart';
import 'package:finnet/features/discover/data/place_counts_api.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/data/repositories/discover_repository_impl.dart';
import 'package:finnet/features/home/presentation/pages/home_page.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:finnet/features/discover/presentation/redesign/location_sheet_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../discover/discover_fakes.dart';
import '../discover/discover_fixtures.dart';
import '../events/events_fakes.dart';
import '../topics/topic_fixtures.dart';

class _Harness {
  _Harness(this.repo, this.went);
  final FakeDiscoverRepository repo;
  final List<String> went;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  FakeDiscoverRepository? repo,
  bool signedIn = false,
  bool settleIt = true,
}) async {
  tallScreen(tester);
  final api = useFakeApi();
  api.on(
      'GET',
      '/events/list?is_following=true&is_ended=false&offset=0&limit=10',
      {'items': []});
  final r = repo ?? FakeDiscoverRepository();
  final went = <String>[];
  Widget stub(GoRouterState s) {
    went.add(s.uri.toString());
    return Scaffold(appBar: AppBar(), body: Text('opened ${s.uri}'));
  }

  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => const Scaffold(body: HomePage())),
    for (final path in [
      '/events/:id',
      '/clubs/:id',
      '/threads/:id',
      '/discover/events',
      '/discover/clubs',
      '/discover/threads',
      '/topics',
      '/topics/:slug',
    ])
      GoRoute(path: path, builder: (_, s) => stub(s)),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      discoverRepositoryProvider.overrideWithValue(r),
      isAuthenticatedProvider.overrideWithValue(signedIn),
      topicDirectoryProvider.overrideWith((ref) => Stream.value(catalogue)),
      // The phone's place refused: the connection guesses again.
      deviceLocationProvider.overrideWithValue(const _NoLocation()),
      placeCountsProvider.overrideWith((ref) async => const PlaceCounts()),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  if (settleIt) await settle(tester);
  return _Harness(r, went);
}

Finder _events() => find.byKey(const ValueKey('discover-home-events'));

/// The clubs in Popular clubs, by id, in order.
List<int> _clubIds() => [
      for (final e in find
          .byWidgetPredicate((w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('discover-club-club-'))
          .evaluate())
        int.parse((e.widget.key! as ValueKey<String>).value.substring('discover-club-club-'.length)),
    ];

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(target, 300, scrollable: scrollableIn('discover-home'));
  await tester.pump();
}

void main() {
  group('signed out', () {
    testWidgets('H5: the nudge, Sign in, the place, what is on, posts, topics, clubs', (tester) async {
      final h = await _pump(tester);

      // Figma H5: the three tabs show; the nudge and an ink Sign in button.
      expect(find.text('FOR YOU'), findsOneWidget);
      expect(find.byKey(const ValueKey('home-sign-in')), findsOneWidget);
      expect(find.byKey(const ValueKey('home-sign-in-nudge')), findsOneWidget);
      expect(find.text('REGISTER IN TWO TAPS'), findsOneWidget);
      // Placed by connection: the server named the city, on the chip.
      expect(find.text('Near Thiruvananthapuram'), findsOneWidget);
      expect(find.descendant(of: _events(), matching: find.text('Hack Night')), findsOneWidget);
      await _scrollTo(tester, find.byKey(const ValueKey('browse-by-topic')));
      await _scrollTo(tester, find.byKey(const ValueKey('discover-home-clubs')));
      expect(find.text('POPULAR CLUBS'), findsOneWidget);

      // Nothing about the person is asked for.
      expect(h.repo.followingCalls, 0);
      expect(h.repo.homeCalls, hasLength(1));
    });

    testWidgets('a post opens the event; See all opens Find events near', (tester) async {
      final h = await _pump(tester);
      await _scrollTo(tester, find.text('Take a closer look').first);
      await tester.tap(find.text('Take a closer look').first);
      await settle(tester);
      expect(h.went.last, '/events/1');
      await tester.pageBack();
      await settle(tester, 16);

      await _scrollTo(tester, find.text('See all 40 events'));
      await tester.tap(find.text('See all 40 events'));
      await settle(tester);
      expect(h.went.last, '/discover/events?sort=distance&near=1');
    });

    testWidgets('a club card opens the club; See all opens the directory', (tester) async {
      final h = await _pump(tester);
      await _scrollTo(tester, find.byKey(const ValueKey('discover-club-club-5')));
      await tester.tap(find.byKey(const ValueKey('discover-club-club-5')));
      await settle(tester);
      expect(h.went.last, '/clubs/5');
      await tester.pageBack();
      await settle(tester, 16);

      await tester.tap(find.descendant(
          of: find.byKey(const ValueKey('discover-home-clubs')), matching: find.text('See all')));
      await settle(tester);
      expect(h.went.last, '/discover/clubs');
    });

    testWidgets('a topic tile opens the topic', (tester) async {
      final h = await _pump(tester);
      await _scrollTo(tester, find.byKey(const ValueKey('browse-by-topic')));
      final tile = find.descendant(
          of: find.byKey(const ValueKey('browse-by-topic')),
          matching: find.byWidgetPredicate((w) =>
              w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('browse-topic-')));
      await tester.tap(tile.first);
      await settle(tester);
      expect(h.went.last, startsWith('/topics/'));
    });

    testWidgets('the place chip offers everywhere instead', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.byKey(const ValueKey('discover-home-where')));
      await settle(tester);
      // The sheet (X9) marks where the page is about.
      expect(find.byWidgetPredicate((w) => w is LocationOptionRow && w.option.selected && w.option.title == 'Thiruvananthapuram'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('discover-where-everywhere')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('discover-where-done')));
      await settle(tester);
      expect(h.went.last, '/discover/events');
    });

    testWidgets('a city picked on the chip: the page is about it', (tester) async {
      final h = await _pump(tester);
      expect(h.repo.homeAts.single, isNull);

      await tester.tap(find.byKey(const ValueKey('discover-home-where')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('discover-where-city-kochi')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('discover-where-done')));
      await settle(tester);

      expect(h.repo.homeAts.last, (lat: 9.982, lng: 76.3));
      expect(find.text('Near Kochi'), findsOneWidget);
      expect(h.went, isEmpty);

      await tester.tap(find.byKey(const ValueKey('discover-home-where')));
      await settle(tester);
      expect(find.byWidgetPredicate((w) => w is LocationOptionRow && w.option.selected && w.option.title == 'Kochi'), findsOneWidget);
      expect(find.text('Use my current location'), findsOneWidget);
    });

    testWidgets('guess again: asked without a point, and the guess kept', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.byKey(const ValueKey('discover-home-where')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('discover-where-city-kochi')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('discover-where-done')));
      await settle(tester);
      expect(find.text('Near Kochi'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('discover-home-where')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('discover-where-current')));
      await settle(tester);

      expect(h.repo.homeAts.last, isNull);
      expect(find.text('Near Thiruvananthapuram'), findsOneWidget);
    });

    testWidgets('the top: the counts the server sent, and quick ways in', (tester) async {
      final h = await _pump(tester);
      expect(find.text("WHAT'S ON"), findsOneWidget);
      expect(find.text('40 events · 12 clubs near you'), findsOneWidget);

      for (final (chip, location) in [
        ('today', '/discover/events?when=today'),
        ('weekend', '/discover/events?when=this_weekend'),
        ('free', '/discover/events?price=free'),
        ('online', '/discover/events?type=online'),
        ('near', '/discover/events?sort=distance&near=1'),
        ('calendar', '/discover/events?view=calendar'),
      ]) {
        await tapVisible(tester, find.byKey(ValueKey('discover-quick-$chip')),
            scrollable: scrollableIn('discover-home-quick'));
        await settle(tester);
        expect(h.went.last, location, reason: chip);
        await tester.pageBack();
        await settle(tester, 16);
      }
    });

    testWidgets('search opens Find events, ready to type', (tester) async {
      final h = await _pump(tester);
      await tester.tap(find.byKey(const ValueKey('home-search')));
      await settle(tester);
      expect(h.went.last, '/discover/events?focus=search');
    });
  });

  group('signed in', () {
    testWidgets('Discover, For you and Following', (tester) async {
      await _pump(tester, signedIn: true);
      expect(find.text('DISCOVER'), findsOneWidget);
      expect(find.text('FOR YOU'), findsOneWidget);
      expect(find.text('FOLLOWING'), findsOneWidget);
    });
  });

  group('states', () {
    testWidgets('loading, then the page', (tester) async {
      final repo = FakeDiscoverRepository()..hold = Completer<void>();
      await _pump(tester, repo: repo, settleIt: false);
      await tester.pump();
      expect(find.byKey(const ValueKey('discover-home-loading')), findsOneWidget);
      repo.hold!.complete();
      await settle(tester);
      expect(find.text('Hack Night'), findsOneWidget);
    });

    testWidgets('empty: it says so, with a way on', (tester) async {
      final repo = FakeDiscoverRepository()..homeResult = Either.right(parseHome(emptyHomeBody()));
      final h = await _pump(tester, repo: repo);

      expect(find.byKey(const ValueKey('discover-home-empty')), findsOneWidget);
      expect(_events(), findsNothing);
      expect(find.text('Everywhere'), findsOneWidget);
      await tester.tap(find.text('Browse all events'));
      await settle(tester);
      expect(h.went.last, '/discover/events');
    });

    testWidgets('an error with nothing saved: a retry that works', (tester) async {
      final repo = FakeDiscoverRepository()..homeResult = Either.left(offline);
      await _pump(tester, repo: repo);

      expect(find.byKey(const ValueKey('discover-home-error')), findsOneWidget);
      repo.homeResult = Either.right(parseHome(homeBody()));
      await tester.tap(find.text('Try Again'));
      await settle(tester);
      expect(find.text('Hack Night'), findsOneWidget);
    });

    testWidgets('offline with a saved copy: the copy, no error', (tester) async {
      final repo = FakeDiscoverRepository()
        ..savedHomeValue = parseHome(homeBody(near: [eventCard(9, name: 'Saved Night', distanceKm: 1)]))
        ..homeResult = Either.left(offline);
      await _pump(tester, repo: repo);

      expect(find.text('Saved Night'), findsOneWidget);
      expect(find.byKey(const ValueKey('discover-home-error')), findsNothing);
    });

    testWidgets('a saved copy is drawn first, then the fresh one', (tester) async {
      final repo = FakeDiscoverRepository()
        ..savedHomeValue = parseHome(homeBody(near: [eventCard(9, name: 'Saved Night', distanceKm: 1)]))
        ..hold = Completer<void>();
      await _pump(tester, repo: repo);
      expect(find.text('Saved Night'), findsOneWidget);

      repo.hold!.complete();
      await settle(tester);
      expect(find.text('Saved Night'), findsNothing);
      expect(find.text('Hack Night'), findsOneWidget);
    });

    testWidgets('posts are the near events; none near: this week', (tester) async {
      final repo = FakeDiscoverRepository()..homeResult = Either.right(parseHome(homeBody(near: [])));
      await _pump(tester, repo: repo);
      expect(find.descendant(of: _events(), matching: find.text('Design Jam')), findsOneWidget);
      expect(find.text('Hack Night'), findsNothing);
    });

    testWidgets('clubs: near, then further, then popular, each once', (tester) async {
      final repo = FakeDiscoverRepository()
        ..homeResult = Either.right(parseHome(homeBody(
          clubs: [clubCard(5, distanceKm: 2), clubCard(8)],
          clubsMore: [clubCard(6, distanceKm: 40), clubCard(5, distanceKm: 2)],
        )));
      await _pump(tester, repo: repo);
      await _scrollTo(tester, find.byKey(const ValueKey('discover-home-clubs')));
      expect(_clubIds().first, 5);
      expect(_clubIds().where((id) => id == 5), hasLength(1));
    });

    testWidgets('not placed: no near quick filter, "Everywhere"', (tester) async {
      final repo = FakeDiscoverRepository()..homeResult = Either.right(parseHome(emptyHomeBody()));
      await _pump(tester, repo: repo);
      expect(find.byKey(const ValueKey('discover-quick-near')), findsNothing);
    });
  });
}

class _NoLocation implements DeviceLocation {
  const _NoLocation();

  @override
  Future<DiscoverPoint?> current() async => null;
}
