import 'package:dio/dio.dart';
import 'package:finnet/features/events/data/datasources/saved_tickets_local_datasource.dart';
import 'package:finnet/features/events/data/repositories/saved_tickets_repository.dart';
import 'package:finnet/features/events/data/ticket_images.dart';
import 'package:finnet/features/events/domain/entities/saved_ticket.dart';
import 'package:finnet/features/events/presentation/pages/events_page.dart';
import 'package:finnet/features/events/presentation/pages/past_events_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_fakes.dart';
import 'events_fakes.dart';

const _past = '/events/list?is_registered=true&is_ended=true&offset=0&limit=10';
const _upcoming =
    '/events/list?is_registered=true&is_ended=false&offset=0&limit=10';

Map<String, dynamic> _event(
  int id, {
  String? name,
  bool attended = false,
  bool? hasCertificate,
  String? certificateUrl,
}) =>
    {
      'id': id,
      'name': name ?? 'Event $id',
      'slug': 'event-$id',
      'club': {'id': 3, 'name': 'Tinkerhub'},
      'category': {'id': 1, 'name': 'Tech'},
      'is_online': false,
      'has_fee': false,
      'event_datetime': '2020-12-01T10:00:00Z',
      'is_registered': true,
      'is_attended': attended,
      if (hasCertificate != null) 'has_certificate': hasCertificate,
      if (certificateUrl != null) 'certificate_url': certificateUrl,
    };

/// No tickets kept on the phone: the Registered tab's background sync
/// has nothing to do.
class _NoTickets extends SavedTicketsRepository {
  _NoTickets()
      : super(
          dio: Dio(),
          local: SavedTicketsLocalDataSource(MemoryStorage()),
        );

  @override
  Future<List<SavedTicket>> saved() async => const [];

  @override
  Future<List<SavedTicket>> refresh() async => const [];
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// [page] inside a router, recording where it goes and with what.
Future<List<(String, Object?)>> _pump(WidgetTester tester, Widget page) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final went = <(String, Object?)>[];
  Widget stub(GoRouterState state) {
    went.add((state.uri.path, state.extra));
    return Scaffold(body: Text('opened ${state.uri.path}'));
  }

  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => Scaffold(body: page)),
    GoRoute(path: '/events/:id', builder: (_, s) => stub(s)),
    GoRoute(path: '/certificates/:id', builder: (_, s) => stub(s)),
    GoRoute(path: '/profile/certificates', builder: (_, s) => stub(s)),
    GoRoute(path: '/profile/certificates/:id', builder: (_, s) => stub(s)),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      savedTicketsRepositoryProvider.overrideWithValue(_NoTickets()),
      ticketImagesProvider.overrideWithValue(MemoryTicketImages()),
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  await _settle(tester);
  return went;
}

/// A certificate's public page, by its public id, as the server sends it.
const _publicId = 'q7Lk2Vb9_xR4mT0aZ-c8NwPe';
const _certificateUrl = 'https://myotherapp.in/certificates/$_publicId';

void main() {
  late RouteAdapter api;

  setUp(() => api = useFakeApi());

  group('the Past tab', () {
    testWidgets(
        'asks for the registrations that have ended (T5): the certificates '
        'ready, an attended one with its certificate, a missed one',
        (tester) async {
      api.on('GET', _past, {
        'items': [
          _event(1,
              name: 'Hack Night',
              attended: true,
              hasCertificate: true,
              certificateUrl: _certificateUrl),
          _event(2, name: 'Design Jam'),
        ],
      });
      await _pump(tester, const PastEventsPage());

      expect(api.sent('GET', _past), hasLength(1));
      expect(find.text('Hack Night'), findsOneWidget);
      expect(find.text('Design Jam'), findsOneWidget);
      expect(find.text('1 certificate ready'), findsOneWidget);
      expect(find.text('From Hack Night'), findsOneWidget);
      expect(find.text('Tue 1 Dec · Attended'), findsOneWidget);
      expect(find.text('Tue 1 Dec · Missed'), findsOneWidget);
      expect(find.text('Certificate'), findsOneWidget);
      expect(find.text('Didn’t check in'), findsOneWidget);
      expect(find.text('DECEMBER 2020'), findsOneWidget);
      expect(find.byKey(const ValueKey('past-certificate-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('past-certificate-2')), findsNothing);
      // A past event is not shared from here.
      expect(find.byKey(const ValueKey('event-share')), findsNothing);
    });

    testWidgets('the award mark opens the certificate inside the app',
        (tester) async {
      api.on('GET', _past, {
        'items': [
          _event(1,
              attended: true,
              hasCertificate: true,
              certificateUrl: _certificateUrl),
        ],
      });
      final went = await _pump(tester, const PastEventsPage());

      await tester.tap(find.byKey(const ValueKey('past-certificate-1')));
      await _settle(tester);

      expect(went.single.$1, '/certificates/$_publicId');
    });

    testWidgets(
        'an older saved address by ticket id opens the person\'s own '
        'certificate screen, never the public route', (tester) async {
      api.on('GET', _past, {
        'items': [
          _event(1,
              attended: true,
              hasCertificate: true,
              certificateUrl: 'https://myotherapp.in/certificates/MOA-1'),
        ],
      });
      final went = await _pump(tester, const PastEventsPage());

      await tester.tap(find.byKey(const ValueKey('past-certificate-1')));
      await _settle(tester);

      expect(went.single.$1, '/profile/certificates/MOA-1');
    });

    testWidgets('the row opens the event, saying it was missed',
        (tester) async {
      api.on('GET', _past, {
        'items': [_event(2)],
      });
      final went = await _pump(tester, const PastEventsPage());

      await tester.tap(find.text('Event 2'));
      await _settle(tester);

      // By its slug, as every T1/T5 row.
      expect(went.single.$1, '/events/event-2');
      expect((went.single.$2 as Map)['status'], 'notAttended');
    });

    testWidgets(
        'a certificate without a check-in (a speaker, say) still offers it',
        (tester) async {
      api.on('GET', _past, {
        'items': [
          _event(3,
              hasCertificate: true,
              certificateUrl: _certificateUrl),
        ],
      });
      await _pump(tester, const PastEventsPage());

      expect(find.byKey(const ValueKey('past-certificate-3')), findsOneWidget);
      expect(find.text('Certificate'), findsOneWidget);
      expect(find.text('Tue 1 Dec · Attended'), findsOneWidget);
    });

    testWidgets('a server that sends the rating: Rate it, or Rated N',
        (tester) async {
      api.on('GET', _past, {
        'items': [
          {..._event(4, attended: true), 'user_rating': null},
          {..._event(5, attended: true), 'user_rating': 4},
          {
            ..._event(6, attended: true, hasCertificate: true, certificateUrl: _certificateUrl),
            'user_rating': null,
          },
        ],
      });
      await _pump(tester, const PastEventsPage());

      expect(find.text('Rate it ★'), findsNWidgets(2));
      expect(find.text('Rated 4★'), findsOneWidget);
    });

    testWidgets('the certificates card opens My certificates', (tester) async {
      api.on('GET', _past, {
        'items': [
          _event(1, name: 'A', attended: true, hasCertificate: true, certificateUrl: _certificateUrl),
          _event(2, name: 'B', attended: true, hasCertificate: true, certificateUrl: _certificateUrl),
          _event(3, name: 'C', attended: true, hasCertificate: true, certificateUrl: _certificateUrl),
        ],
      });
      final went = await _pump(tester, const PastEventsPage());

      expect(find.text('3 certificates ready'), findsOneWidget);
      expect(find.text('From A, B and 1 more'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('certificates-ready')));
      await _settle(tester);
      expect(went.single.$1, '/profile/certificates');
    });

    testWidgets('with none, says there are no completed events',
        (tester) async {
      api.on('GET', _past, {'items': []});
      await _pump(tester, const PastEventsPage());

      expect(find.text('You are not having any completed events'),
          findsOneWidget);
    });
  });

  testWidgets('My tickets (T1): UPCOMING first, then PAST at a tap',
      (tester) async {
    api
      ..on('GET', _upcoming, {
        'items': [
          {
            ..._event(5, name: 'Coming Up'),
            'event_datetime': '2030-12-01T10:00:00Z',
            'is_attended': false,
            'ticket_url': 'https://myotherapp.in/tickets/T-5',
            'is_paid': true,
          },
        ],
      })
      ..on('GET', _past, {
        'items': [_event(1, name: 'Hack Night', attended: true)],
      });
    await _pump(tester, const EventsPage());

    expect(find.text('My tickets'), findsOneWidget);
    expect(find.text('UPCOMING'), findsOneWidget);
    expect(find.text('PAST'), findsOneWidget);
    expect(find.text('SAVED'), findsOneWidget);
    // The next ticket, as T1's card.
    expect(find.text('Coming Up'), findsOneWidget);
    expect(find.byKey(const ValueKey('ticket-next-5')), findsOneWidget);
    expect(find.text('Show ticket'), findsOneWidget);

    await tester.tap(find.text('PAST'));
    await tester.pumpAndSettle();

    expect(find.text('Hack Night'), findsOneWidget);
    expect(find.text('Attended'), findsOneWidget);
    expect(api.sent('GET', _past), hasLength(1));
  });
}
