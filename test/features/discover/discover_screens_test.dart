import 'package:finnet/core/error/either.dart';
import 'package:finnet/core/error/failures.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/discover/data/models/discover_models.dart';
import 'package:finnet/features/discover/data/repositories/discover_repository_impl.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/discover_routes.dart';
import 'package:finnet/features/threads/data/repositories/thread_repository_impl.dart';
import 'package:finnet/features/threads/domain/entities/thread.dart';
import 'package:finnet/features/threads/domain/repositories/thread_repository.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:finnet/features/clubs/data/club_list_actions.dart';
import 'package:finnet/features/clubs/domain/club_summary.dart';
import 'package:finnet/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:finnet/features/profile/domain/entities/profile_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../events/events_fakes.dart' show FakeProfileRepository;
import '../topics/topic_fixtures.dart';
import 'discover_fakes.dart';
import 'discover_fixtures.dart';

class _Threads implements ThreadRepository {
  final likes = <String>[];
  final reads = <String>[];
  Result<Thread> thread =
      Either.left(const ServerFailure(message: 'Not found', code: '404'));

  @override
  Future<Result<Thread>> getThread(String threadId) async {
    reads.add(threadId);
    return thread;
  }

  @override
  Future<Result<LikeResult>> toggleLike(String threadId) async {
    likes.add(threadId);
    return Either.right(const LikeResult(liked: true, likes: 5));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} not needed here');
}

class _Actions extends ClubListActions {
  final calls = <(int, bool)>[];

  @override
  Future<bool?> setFollowing(int clubId, {required bool follow}) async {
    calls.add((clubId, follow));
    return follow;
  }
}

class _Harness {
  _Harness(this.repo, this.threads, this.router, this.went);
  final FakeDiscoverRepository repo;
  final _Threads threads;
  final GoRouter router;
  final List<String> went;
}

Future<_Harness> _pump(
  WidgetTester tester,
  String location, {
  FakeDiscoverRepository? repo,
  bool signedIn = false,
  List<Override> overrides = const [],
}) async {
  tallScreen(tester);
  final r = repo ?? FakeDiscoverRepository();
  final threads = _Threads();
  final went = <String>[];
  Widget stub(GoRouterState s) {
    went.add(s.uri.toString());
    return Scaffold(appBar: AppBar(), body: Text('opened ${s.uri}'));
  }

  final router = GoRouter(initialLocation: location, routes: [
    ...discoverRoutes,
    GoRoute(path: '/events/:id', builder: (_, s) => stub(s)),
    GoRoute(path: '/clubs/:id', builder: (_, s) => stub(s)),
    GoRoute(path: '/threads/:id', builder: (_, s) => stub(s)),
    GoRoute(path: '/auth/onboarding', builder: (_, s) => stub(s)),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      discoverRepositoryProvider.overrideWithValue(r),
      threadRepositoryProvider.overrideWithValue(threads),
      isAuthenticatedProvider.overrideWithValue(signedIn),
      topicDirectoryProvider.overrideWith((ref) => Stream.value(catalogue)),
      ...overrides,
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await settle(tester);
  return _Harness(r, threads, router, went);
}

void main() {
  group('find clubs', () {
    testWidgets('signed out: the clubs around the place; a row opens the club',
        (tester) async {
      final h = await _pump(tester, '/discover/clubs');

      expect(find.text('Tinkerhub'), findsOneWidget);
      expect(find.text('IEEE SB'), findsOneWidget);
      expect(h.repo.clubCalls.single.$1, ClubFilters.none);
      // Figma X8: the group named after the place, each row its first
      // interest and followers; the search counts the directory.
      expect(find.text('AROUND THIRUVANANTHAPURAM'), findsOneWidget);
      expect(find.text('Coding · 1.2k followers'), findsWidgets);
      expect(find.text('Search 2 clubs'), findsOneWidget);
      // Signed out: no "Your college".
      expect(find.byKey(const ValueKey('club-chip-college')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('discover-club-club-1')));
      await settle(tester);
      expect(h.went.single, '/clubs/1');
    });

    testWidgets('signed out, Follow asks them to sign in first',
        (tester) async {
      final h = await _pump(tester, '/discover/clubs');
      await tester.tap(find.byKey(const ValueKey('discover-club-follow-1')));
      await settle(tester);
      expect(h.went.single, startsWith('/auth/onboarding'));
    });

    testWidgets('a topic chip narrows the list; All takes it off',
        (tester) async {
      final h = await _pump(tester, '/discover/clubs');
      await tapVisible(tester, find.byKey(const ValueKey('club-topic-arts')),
          scrollable: scrollableIn('discover-club-chips'));
      await settle(tester);
      expect(h.repo.clubCalls.last.$1.topic, 'arts');
      // Narrowed: one list, counted.
      expect(find.text('2 CLUBS'), findsOneWidget);

      await tapVisible(tester, find.byKey(const ValueKey('club-chip-all')),
          scrollable: scrollableIn('discover-club-chips'), delta: -150);
      await settle(tester);
      expect(h.repo.clubCalls.last.$1.topic, isNull);
    });

    testWidgets('a link\'s interest shows as a picked chip; a tap drops it',
        (tester) async {
      final h = await _pump(tester, '/discover/clubs?q=robo&interest=6');
      expect(h.repo.clubCalls.last.$1.interest, 6);
      final chip = find.byKey(const ValueKey('club-interest-6'));
      expect(find.descendant(of: chip, matching: find.text('Coding')),
          findsOneWidget);
      await tester.tap(chip);
      await settle(tester);
      expect(h.repo.clubCalls.last.$1.interest, isNull);
      expect(h.repo.clubCalls.last.$1.q, 'robo');
    });

    testWidgets('a search asks the server', (tester) async {
      final h = await _pump(tester, '/discover/clubs');
      await tester.enterText(
          find.descendant(
              of: find.byKey(const ValueKey('discover-club-search')),
              matching: find.byType(EditableText)),
          'ieee');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await settle(tester);
      expect(h.repo.clubCalls.last.$1.q, 'ieee');
    });

    testWidgets('signed in: the college\'s clubs first; Follow flips',
        (tester) async {
      final profiles = FakeProfileRepository()
        ..profile = const UserProfile(
          id: 'u-1',
          fullName: 'Asha Menon',
          email: 'asha@example.com',
          phone: '9876543210',
          organization: Organization(
              id: 9, name: 'College of Engineering Trivandrum (CET)'),
        );
      final actions = _Actions();
      await _pump(tester, '/discover/clubs', signedIn: true, overrides: [
        profileRepositoryProvider.overrideWithValue(profiles),
        clubListActionsProvider.overrideWithValue(actions),
        followedClubsProvider.overrideWith((ref) async => const []),
        collegeClubsProvider.overrideWith((ref, org) async => [
              const ClubSummary(
                  id: 1,
                  name: 'Tinkerhub',
                  interests: ['Development'],
                  followersCount: 184,
                  isFollowing: true),
            ]),
      ]);

      expect(find.text('AT CET · 1 CLUB'), findsOneWidget);
      expect(find.text('Development · 184 followers'), findsOneWidget);
      // The college's club is not listed again around the place.
      expect(find.byKey(const ValueKey('discover-club-club-1')),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('discover-club-follow-1')),
              matching: find.text('Following')),
          findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('discover-club-follow-2')));
      await settle(tester);
      expect(actions.calls, [(2, true)]);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('discover-club-follow-2')),
              matching: find.text('Following')),
          findsOneWidget);

      // "Your college": its clubs alone.
      await tester.tap(find.byKey(const ValueKey('club-chip-college')));
      await settle(tester);
      expect(find.byKey(const ValueKey('discover-club-club-2')), findsNothing);
    });

    testWidgets("a card's own is_following wins over the followed list", (tester) async {
      final repo = FakeDiscoverRepository()
        ..onClubs = (_, __) => Either.right(parseClubResults(clubsPage([
              {...clubCard(4, name: 'Robocet'), 'is_following': true},
              {...clubCard(5, name: 'IEDC'), 'is_following': false},
            ])));
      await _pump(tester, '/discover/clubs', repo: repo, signedIn: true, overrides: [
        followedClubsProvider.overrideWith((ref) async => const [ClubSummary(id: 5, name: 'IEDC')]),
      ]);
      Finder label(int id, String text) => find.descendant(
          of: find.byKey(ValueKey('discover-club-follow-$id')), matching: find.text(text));
      expect(label(4, 'Following'), findsOneWidget);
      expect(label(5, 'Follow'), findsOneWidget);
    });

    testWidgets('nothing matches', (tester) async {
      final repo = FakeDiscoverRepository()
        ..onClubs =
            (_, __) => Either.right(parseClubResults(clubsPage(const [])));
      await _pump(tester, '/discover/clubs?topic=arts', repo: repo);
      expect(
          find.byKey(const ValueKey('discover-clubs-empty')), findsOneWidget);
      expect(find.text('Clear search and filters'), findsOneWidget);
    });
  });

  group('from the clubs (every club\'s posts)', () {
    testWidgets('the posts; a card opens the post', (tester) async {
      final h = await _pump(tester, '/discover/threads');
      expect(find.text('Hello from the club'), findsOneWidget);

      await tester.tap(find.text('Hello from the club'));
      await settle(tester);
      expect(h.went.single, '/threads/t-1');
    });

    testWidgets('back from a post, its card is read again', (tester) async {
      final h = await _pump(tester, '/discover/threads');
      h.threads.thread =
          Either.right(parseThread(threadOut('t-1', body: 'Edited'))!);
      await tester.tap(find.text('Hello from the club'));
      await settle(tester);
      h.router.pop();
      await settle(tester, 12);
      expect(h.threads.reads, ['t-1']);
      expect(find.text('Edited'), findsOneWidget);

      // Removed meanwhile: the card goes.
      h.threads.thread =
          Either.left(const ServerFailure(message: 'Not found', code: '404'));
      await tester.tap(find.text('Edited'));
      await settle(tester);
      h.router.pop();
      await settle(tester, 12);
      expect(find.text('Edited'), findsNothing);
      expect(
          find.byKey(const ValueKey('discover-threads-empty')), findsOneWidget);
    });

    testWidgets('signed out, a like asks to sign in and sends nothing',
        (tester) async {
      final h = await _pump(tester, '/discover/threads');
      await tester.tap(find.byKey(const ValueKey('thread-like')));
      await tester.pump();
      expect(find.text('Sign in to like posts.'), findsOneWidget);
      expect(h.threads.likes, isEmpty);
    });

    testWidgets('signed in, a like goes through and shows', (tester) async {
      final h = await _pump(tester, '/discover/threads', signedIn: true);
      await tester.tap(find.byKey(const ValueKey('thread-like')));
      await settle(tester);
      expect(h.threads.likes, ['t-1']);
      expect(find.text('5'), findsOneWidget);
    });

    testWidgets('no posts yet', (tester) async {
      final repo = FakeDiscoverRepository()
        ..onThreads =
            (_) => Either.right(parseThreadsPage(threadsPage(const [])));
      await _pump(tester, '/discover/threads', repo: repo);
      expect(
          find.byKey(const ValueKey('discover-threads-empty')), findsOneWidget);
    });
  });

  group('topics', () {
    testWidgets('every topic as a card; a card opens its page', (tester) async {
      final h = await _pump(tester, '/topics');
      expect(
          find.byKey(const ValueKey('topic-card-development')), findsOneWidget);
      expect(find.byKey(const ValueKey('topic-card-arts')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('topic-card-development')));
      await settle(tester);
      expect(h.repo.topicCalls, ['development']);
      expect(find.byKey(const ValueKey('topic-page')), findsOneWidget);
      expect(find.text('Development'), findsWidgets);
    });
  });

  group('a topic\'s page', () {
    testWidgets('the topic, its numbers, its events and its clubs',
        (tester) async {
      final h = await _pump(tester, '/topics/development');

      expect(find.text('Development'), findsWidgets);
      // Figma X7's numbers.
      for (final text in ['12', 'upcoming', '30', 'clubs']) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      // Events and clubs in the topic, everywhere.
      final events = h.repo.eventCalls.single.$1;
      expect([events.topic, events.interest, events.place],
          ['development', null, DiscoverPlace.everywhere]);
      expect(h.repo.clubCalls.single.$1.topic, 'development');
      expect(find.text('Hack Night'), findsOneWidget);
      expect(find.text('See all 12'), findsOneWidget);
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('topic-clubs')), 300,
          scrollable: scrollableIn('topic-page'));
      expect(find.byKey(const ValueKey('topic-clubs')), findsOneWidget);
      // The other topics.
      await tester.scrollUntilVisible(
          find.byKey(const ValueKey('topic-chip-arts')), 300,
          scrollable: scrollableIn('topic-page'));
      await tester.tap(find.byKey(const ValueKey('topic-chip-arts')));
      await settle(tester);
      expect(h.repo.topicCalls.last, 'arts');
    });

    testWidgets('signed out, Follow topic asks them to sign in first',
        (tester) async {
      final h = await _pump(tester, '/topics/development');
      await tester.tap(find.byKey(const ValueKey('topic-follow')));
      await settle(tester);
      expect(h.went.single, startsWith('/auth/onboarding'));
    });

    testWidgets('a link\'s interest narrows it; its chip takes it off',
        (tester) async {
      final h = await _pump(tester, '/topics/development?interest=6');
      expect(h.repo.eventCalls.last.$1.interest, 6);
      expect(h.repo.clubCalls.last.$1.interest, 6);
      expect(find.text('CLUBS IN CODING'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('topic-interest-6')));
      await settle(tester);
      expect(h.repo.eventCalls.last.$1.interest, isNull);
    });

    testWidgets('?interest= in the address starts narrowed', (tester) async {
      final h = await _pump(tester, '/topics/development?interest=3');
      expect(h.repo.eventCalls.single.$1.interest, 3);
    });

    testWidgets("another topic's interest in the address is ignored",
        (tester) async {
      final h = await _pump(tester, '/topics/development?interest=15');
      expect(h.repo.eventCalls.single.$1.interest, isNull);
    });

    testWidgets('no events in it: says so, with a way on', (tester) async {
      final repo = FakeDiscoverRepository()
        ..onEvents =
            (_, __) => Either.right(parseEventResults(eventsPage(const [])));
      await _pump(tester, '/topics/development', repo: repo);
      expect(find.byKey(const ValueKey('topic-events-empty')), findsOneWidget);
      expect(find.text('Browse all events'), findsOneWidget);
    });

    testWidgets('a topic nobody has: the page says so', (tester) async {
      final repo = FakeDiscoverRepository()
        ..onTopic = (_) =>
            Either.left(const ServerFailure(message: 'Not found', code: '404'));
      await _pump(tester, '/topics/nope', repo: repo);
      expect(find.byKey(const ValueKey('topic-missing')), findsOneWidget);
    });

    testWidgets('a server without the route: the directory has it',
        (tester) async {
      final repo = FakeDiscoverRepository()
        ..onTopic = (_) =>
            Either.left(const ServerFailure(message: 'Not found', code: '404'));
      await _pump(tester, '/topics/arts', repo: repo);
      expect(find.byKey(const ValueKey('topic-missing')), findsNothing);
      expect(find.text('Arts'), findsWidgets);
    });

    testWidgets('offline with nothing saved: an error to retry',
        (tester) async {
      final repo = FakeDiscoverRepository()
        ..onTopic = (_) => Either.left(offline);
      final h = await _pump(tester, '/topics/zzz', repo: repo);
      expect(find.text('Try Again'), findsOneWidget);
      h.repo.onTopic = (_) => Either.right(parseTopic(developmentTopicBody)!);
      await tester.tap(find.text('Try Again'));
      await settle(tester);
      expect(find.byKey(const ValueKey('topic-page')), findsOneWidget);
      expect(find.text('Development'), findsWidgets);
    });
  });

  test('every discover screen is a discover location', () {
    for (final location in [
      '/discover/events?when=today',
      '/discover/clubs',
      '/discover/threads',
      '/topics',
      '/topics/arts?interest=15',
    ]) {
      expect(isDiscoverLocation(location), isTrue, reason: location);
    }
    expect(isDiscoverLocation('/events/3'), isFalse);
    expect(isDiscoverLocation('/profile'), isFalse);
  });

  test('the locations carry the filters', () {
    expect(findEventsLocation(const EventFilters(price: EventPrice.free)),
        '/discover/events?price=free');
    expect(
        findEventsLocation(EventFilters.none, calendar: true, month: '2026-11'),
        '/discover/events?view=calendar&month=2026-11');
    expect(clubsDirectoryLocation(const ClubFilters(topic: 'arts')),
        '/discover/clubs?topic=arts');
    expect(topicLocation('deep-tech', interest: 2),
        '/topics/deep-tech?interest=2');
  });
}
