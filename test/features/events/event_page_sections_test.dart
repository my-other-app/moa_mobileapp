import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/events/domain/event_page_rules.dart';
import 'package:finnet/features/events/presentation/pages/individual_event_page.dart';
import 'package:finnet/features/events/presentation/utils/event_calendar.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/event_entries.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/event_venue.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/hosted_by.dart';
import 'package:finnet/features/events/presentation/widgets/event_page/register_bar_parts.dart';
import 'package:finnet/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:finnet/features/payments/domain/in_app_sale_policy.dart';
import 'package:finnet/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:finnet/shared/utils/external_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'event_page_fixtures.dart';
import 'events_fakes.dart';

/// What a test's page did outside itself.
class _Harness {
  final List<Uri> opened = [];
  final List<CalendarEntry> calendar = [];
  final List<(String, Object?)> went = [];
  late GoRouter router;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// The event page at `/events/{ref}` inside a router whose other pages
/// record where the page sent the person.
Future<_Harness> _pump(
  WidgetTester tester, {
  String ref = '7',
  bool signedIn = true,
  bool calendarOpens = true,
}) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final h = _Harness();
  Widget record(GoRouterState state, String label) {
    h.went.add((state.uri.toString(), state.extra));
    return Scaffold(body: Text(label));
  }

  h.router = GoRouter(initialLocation: '/events/$ref', routes: [
    GoRoute(
      path: '/events/:eventId',
      builder: (_, state) => IndividualEventPage(
        eventRef: state.pathParameters['eventId'],
        eventId: eventIdOf(state.pathParameters['eventId']!),
      ),
      routes: [
        GoRoute(
            path: 'register', builder: (_, s) => record(s, 'the form')),
        GoRoute(path: 'compete', builder: (_, s) => record(s, 'your team')),
      ],
    ),
    GoRoute(path: '/clubs/:id', builder: (_, s) => record(s, 'the club')),
    GoRoute(
        path: '/auth/onboarding', builder: (_, s) => record(s, 'sign in')),
    GoRoute(
        path: '/feedback/:e/:r', builder: (_, s) => record(s, 'the survey')),
    GoRoute(
        path: '/speakers/:slug', builder: (_, s) => record(s, 'the speaker')),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      paymentRepositoryProvider.overrideWithValue(FakePaymentRepository()),
      isAuthenticatedProvider.overrideWithValue(signedIn),
      linkLauncherProvider.overrideWithValue((uri) async {
        h.opened.add(uri);
        return true;
      }),
      calendarAdderProvider.overrideWithValue((entry) async {
        h.calendar.add(entry);
        return calendarOpens;
      }),
    ],
    child: MaterialApp.router(routerConfig: h.router),
  ));
  await _settle(tester);
  return h;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  late RouteAdapter api;

  setUp(() => api = useFakeApi());

  group('the sections the website shows', () {
    testWidgets('from /discover/events: speakers, venue, guidelines, team, '
        'contact, seats and the rails', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage());
      await _pump(tester);

      // Figma E1: speaker cards, the venue card, and Need help? rows that
      // open the guidelines and the organiser's contact in sheets.
      expect(find.text('Speakers'), findsOneWidget);
      expect(find.text('Ananya Iyer'), findsOneWidget);
      expect(find.text('ML engineer, Sarvam'), findsOneWidget);
      expect(find.text('Venue'), findsOneWidget);
      expect(find.text('Participant guidelines'), findsOneWidget);
      expect(find.text('Organising team'), findsOneWidget);
      expect(find.text('Rahul Nair'), findsOneWidget);
      expect(find.text('Message the organiser'), findsOneWidget);
      await _tap(tester, find.text('Message the organiser'));
      expect(find.text('Reach Asha, who is organising this event.'),
          findsOneWidget);
      expect(find.text('hello@tinkerhub.org'), findsOneWidget);
      Navigator.of(tester.element(find.text('hello@tinkerhub.org'))).pop();
      await _settle(tester);
      expect(find.text('More from Tinkerhub'), findsOneWidget);
      expect(find.text('Arduino Day'), findsOneWidget);
      expect(find.text('Similar events'), findsOneWidget);
      expect(find.text('Rust Meetup'), findsOneWidget);
      expect(find.text('1.2K followers'), findsOneWidget);

      // The seats, with the button.
      expect(find.byKey(SeatsMeter.meterKey), findsOneWidget);
      expect(find.text('82 going · 38 seats left'), findsOneWidget);
      expect(find.widgetWithText(MoaButton, 'REGISTER NOW'), findsOneWidget);

      // Public, and the same for everyone: sent without the token.
      final sent = api.sent('GET', '/discover/events/7').single;
      expect(sent.extra['skipAuth'], isTrue);
    });

    testWidgets(
        "pulling down reads the page again: an organiser's edit to a "
        'speaker shows without leaving it', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage())
        ..on(
            'GET',
            '/discover/events/7',
            discoverEventPage(speakers: [
              {
                'id': 11,
                'name': 'Ananya Iyer',
                'designation': 'Research lead, Sarvam',
                'photo': null,
                'bio': 'Ananya builds speech models for Indian languages.',
                'link': 'https://www.linkedin.com/in/ananya',
              },
            ]));
      await _pump(tester);
      expect(find.text('ML engineer, Sarvam'), findsOneWidget);
      final infoReads = api.sent('GET', '/events/info/7').length;

      final refresh = find.byKey(IndividualEventPage.refreshKey);
      expect(refresh, findsOneWidget);
      // A pull past the mark: the test's screen is tall, so the mark is far.
      await tester.drag(find.text('Venue'), const Offset(0, 1000));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await _settle(tester);

      expect(api.sent('GET', '/discover/events/7'), hasLength(2));
      expect(api.sent('GET', '/events/info/7').length, greaterThan(infoReads));
      expect(find.text('Research lead, Sarvam'), findsOneWidget);
      expect(find.text('ML engineer, Sarvam'), findsNothing);
    });

    testWidgets('in the website\'s order: about, speakers, agenda, venue, '
        'guidelines, team, contact, then the rails', (tester) async {
      api
        ..on('GET', '/events/info/7',
            eventInfo(extra: {'about': 'A night of building things.'}))
        ..on('GET', '/discover/events/7', discoverEventPage())
        ..on('GET', '/events/7/agenda', {
          'timezone': 'Asia/Kolkata',
          'items': [
            {
              'id': 1,
              'starts_at': '2030-12-01T10:00:00Z',
              'title': 'Doors open',
            },
          ],
        });
      await _pump(tester);

      // Figma E1's order: About, Agenda, Speakers, Venue, Need help?; then
      // the sections it has no frame for.
      final tops = [
        'A night of building things.',
        'Agenda',
        'Speakers',
        'Venue',
        'Participant guidelines',
        'Message the organiser',
        'Organising team',
        'More from Tinkerhub',
        'Similar events',
      ].map((t) => tester.getTopLeft(find.text(t)).dy).toList();
      expect(tops, orderedEquals([...tops]..sort()));
    });

    testWidgets("an agenda session's speaker with a page opens it; one "
        'without, and old free text, stay as they were', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage())
        ..on('GET', '/events/7/agenda', {
          'timezone': 'Asia/Kolkata',
          'items': [
            {
              'id': 1,
              'starts_at': '2030-12-01T10:00:00Z',
              'title': 'Keynote',
              'speaker': 'Ananya Iyer, Ravi K',
              'location': 'Main hall',
              'event_speaker_ids': [11, 12],
              'speakers': [
                {
                  'event_speaker_id': 11,
                  'name': 'Ananya Iyer',
                  'photo_thumbnail': null,
                  'profile_slug': 'ananya-iyer',
                },
                {
                  'event_speaker_id': 12,
                  'name': 'Ravi K',
                  'photo_thumbnail': null,
                  'profile_slug': null,
                },
              ],
            },
            {
              'id': 2,
              'starts_at': '2030-12-01T11:00:00Z',
              'title': 'Lightning talks',
              'speaker': 'Meera S',
              'location': 'Room 2',
            },
          ],
        });
      final h = await _pump(tester);
      // The body lists the slots; the full agenda (with its speakers) is a
      // sheet.
      await _tap(tester, find.text('Full agenda'));

      // The linked speakers stand alone; the names are not repeated.
      expect(find.text('Main hall'), findsWidgets);
      expect(find.text('Ananya Iyer, Ravi K · Main hall'), findsNothing);
      // An older session: its free text, as before, and nothing to tap.
      expect(find.text('Meera S · Room 2'), findsOneWidget);

      // A hidden profile is named but opens nothing.
      final ravi = find.descendant(
          of: find.byKey(const ValueKey('agenda-speaker-12')),
          matching: find.text('Ravi K'));
      await _tap(tester, ravi);
      expect(h.went.where((w) => w.$1.startsWith('/speakers/')), isEmpty);

      final ananya = find.descendant(
          of: find.byKey(const ValueKey('agenda-speaker-11')),
          matching: find.text('Ananya Iyer'));
      await _tap(tester, ananya);
      await tester.pumpAndSettle();
      expect(find.text('the speaker'), findsOneWidget);
      expect(h.went.last.$1, '/speakers/ananya-iyer');
    });

    testWidgets("a speaker's sheet has their bio and their link",
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage());
      final h = await _pump(tester);

      await _tap(tester, find.text('Ananya Iyer'));
      expect(find.text('Ananya builds speech models for Indian languages.'),
          findsOneWidget, reason: 'the sheet (the card has no bio)');
      await tester.tap(find.widgetWithText(OutlinedButton, 'LinkedIn'));
      await _settle(tester);
      expect(h.opened.single.toString(), 'https://www.linkedin.com/in/ananya');
    });

    testWidgets("a speaker with a page opens it, and shows their talk",
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on(
            'GET',
            '/discover/events/7',
            discoverEventPage(speakers: [
              {
                'id': 11,
                'name': 'Ananya Iyer',
                'designation': 'ML engineer, Sarvam',
                'photo': null,
                'bio': 'Ananya builds speech models for Indian languages.',
                'link': 'https://www.linkedin.com/in/ananya',
                'profile_slug': 'ananya-iyer',
                'talk_title': 'Speech models for Bharat',
              },
            ]));
      final h = await _pump(tester);

      // The card is Figma's (photo, name, role); the talk is on their page.
      await _tap(tester, find.text('Ananya Iyer'));
      await tester.pumpAndSettle();

      expect(find.text('the speaker'), findsOneWidget);
      expect(h.went.last.$1, '/speakers/ananya-iyer');
    });

    testWidgets('a speaker without a page (hidden, or an older server) opens '
        'the sheet, as before', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on(
            'GET',
            '/discover/events/7',
            discoverEventPage(speakers: [
              {
                'id': 11,
                'name': 'Ananya Iyer',
                'bio': 'Ananya builds speech models for Indian languages.',
                'profile_slug': null,
              },
            ]));
      final h = await _pump(tester);

      await _tap(tester, find.text('Ananya Iyer'));
      expect(find.text('the speaker'), findsNothing);
      expect(h.went.where((w) => w.$1.startsWith('/speakers/')), isEmpty);
      expect(find.text('Ananya builds speech models for Indian languages.'),
          findsOneWidget, reason: 'the sheet (the card has no bio)');
    });

    testWidgets("a team member's sheet has their links, and no unsafe one",
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage());
      await _pump(tester);

      await _tap(tester, find.text('Rahul Nair'));
      expect(find.widgetWithText(OutlinedButton, 'Instagram'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'X'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Website'), findsNothing);
    });

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('Directions open the maps app on ${platform.name}',
          (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        api
          ..on('GET', '/events/info/7', eventInfo())
          ..on('GET', '/discover/events/7', discoverEventPage());
        final h = await _pump(tester);

        await _tap(tester, find.text('Directions'));
        expect(
          h.opened.single.toString(),
          platform == TargetPlatform.iOS
              ? 'https://maps.apple.com/?daddr=9.9312%2C76.2673&q=CET'
              : 'https://www.google.com/maps/dir/?api=1&destination=9.9312%2C76.2673',
        );
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('a card in a rail opens that event', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage());
      await _pump(tester);

      api.on('GET', '/events/info/8', eventInfo(id: 8, slug: 'arduino-day'));
      await _tap(tester, find.byKey(const ValueKey('rail-event-8')));
      // Event 8's page, over this one.
      expect(api.sent('GET', '/events/info/8'), hasLength(1));
      expect(find.byType(IndividualEventPage, skipOffstage: false),
          findsNWidgets(2));

    });

    testWidgets('"See all" beside "More from" opens the club', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage());
      final h = await _pump(tester);

      await _tap(tester, find.widgetWithText(TextButton, 'See all'));
      expect(h.went.single.$1, '/clubs/3');
    });

    testWidgets('the contact is mailed and called from the page',
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage());
      final h = await _pump(tester);

      await _tap(tester, find.text('Message the organiser'));
      await _tap(tester, find.text('hello@tinkerhub.org'));
      await _tap(tester, find.text('+91 98765 43210'));
      expect(h.opened.map((u) => u.toString()),
          ['mailto:hello@tinkerhub.org', 'tel:+919876543210']);
    });

    testWidgets(
        'a non-public event (the website API says 404) shows what '
        '/events/info has', (tester) async {
      api.on(
          'GET',
          '/events/info/7',
          eventInfo(extra: {
            'speakers': [
              {'id': 1, 'name': 'Ravi Kumar', 'designation': 'Host'},
            ],
            'event_guidelines': 'Be kind.',
            'contact_name': 'Asha',
            'contact_email': 'asha@example.com',
            'lat': 9.93,
            'lng': 76.26,
          }));
      await _pump(tester);

      expect(find.text('Ravi Kumar'), findsOneWidget);
      expect(find.text('Participant guidelines'), findsOneWidget);
      expect(find.text('Message the organiser'), findsOneWidget);
      await _tap(tester, find.text('Participant guidelines'));
      expect(find.text('Be kind.'), findsOneWidget);
      // The guidelines are a page now (Figma E11): its route takes longer.
      Navigator.of(tester.element(find.text('Be kind.'))).pop();
      await _settle(tester);
      await _settle(tester);
      await _tap(tester, find.text('Message the organiser'));
      expect(find.text('asha@example.com'), findsOneWidget);
      Navigator.of(tester.element(find.text('asha@example.com'))).pop();
      await _settle(tester);
      expect(find.text('Pinned on the map'), findsOneWidget);
      expect(find.text('Similar events'), findsNothing);
      expect(find.byKey(SeatsMeter.meterKey), findsNothing);
      expect(find.widgetWithText(MoaButton, 'REGISTER NOW'), findsOneWidget);
    });

    testWidgets('every field missing is tolerated: no section, no crash',
        (tester) async {
      api
        ..on('GET', '/events/info/7', {'id': 7})
        ..on('GET', '/discover/events/7', {
          'event': {'id': 7},
        });
      await _pump(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Speakers'), findsNothing);
      expect(find.text('Participant guidelines'), findsNothing);
      expect(find.text('Message the organiser'), findsNothing);
      expect(find.text('Similar events'), findsNothing);
      expect(find.byType(IndividualEventPage), findsOneWidget);
    });

    testWidgets('an online event says the link comes with the ticket',
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo(isOnline: true))
        ..on('GET', '/discover/events/7',
            discoverEventPage(isOnline: true, lat: null, lng: null));
      await _pump(tester);

      expect(find.text('Online event'), findsOneWidget);
      expect(find.text('Directions'), findsNothing);
    });
  });

  group('the register button', () {
    testWidgets('a full event: no waitlist, so the button is off',
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on(
            'GET',
            '/discover/events/7',
            discoverEventPage(
                status: 'full',
                registrationOpen: false,
                going: 120,
                seatsLeft: 0));
      await _pump(tester);

      final button = tester
          .widget<MoaButton>(find.widgetWithText(MoaButton, 'EVENT FULL'));
      expect(button.onPressed, isNull);
      expect(find.text('All 120 seats are taken.'), findsOneWidget);
      expect(find.byKey(SeatsMeter.meterKey), findsOneWidget);
    });

    testWidgets('few seats left is said, and still registers', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7',
            discoverEventPage(going: 117, seatsLeft: 3));
      await _pump(tester);

      expect(find.text('Only 3 seats left'), findsOneWidget);
      final button = tester.widget<MoaButton>(
          find.widgetWithText(MoaButton, 'REGISTER NOW'));
      expect(button.onPressed, isNotNull);
    });

    testWidgets('not open yet says when it opens', (tester) async {
      api.on('GET', '/events/info/7',
          eventInfo(regStart: '2030-11-18T03:30:00Z'));
      await _pump(tester);

      final button = tester.widget<MoaButton>(find.byWidgetPredicate(
          (w) => w is MoaButton && w.label.startsWith('REGISTRATION OPENS')));
      expect(button.onPressed, isNull);
    });

    testWidgets('signed out, Register asks to sign in and comes back here',
        (tester) async {
      api.on('GET', '/events/info/7', eventInfo());
      final h = await _pump(tester, signedIn: false);

      await tester.tap(find.widgetWithText(MoaButton, 'REGISTER NOW'));
      await _settle(tester);
      expect(find.byKey(const ValueKey('sign-in-prompt')), findsOneWidget);
      expect(h.went, isEmpty, reason: 'not to the form');

      await tester.tap(find.byKey(const ValueKey('sign-in-prompt-go')));
      await _settle(tester);
      expect(h.went.single.$1, '/auth/onboarding?from=%2Fevents%2F7');
      expect(signInLocationFrom(h.went.single.$1), '/events/7');
    });

    testWidgets('signed out, the page and its rails work as for anyone',
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage());
      await _pump(tester, signedIn: false);

      expect(tester.takeException(), isNull);
      expect(find.text('Speakers'), findsOneWidget);
      expect(find.text('Similar events'), findsOneWidget);
      expect(find.text('More from Tinkerhub'), findsOneWidget);
      expect(find.widgetWithText(MoaButton, 'REGISTER NOW'), findsOneWidget);
    });

    testWidgets('signed out, "Not now" leaves them on the event',
        (tester) async {
      api.on('GET', '/events/info/7', eventInfo());
      final h = await _pump(tester, signedIn: false);

      await tester.tap(find.widgetWithText(MoaButton, 'REGISTER NOW'));
      await _settle(tester);
      await tester.tap(find.text('Not now'));
      await _settle(tester);
      expect(h.went, isEmpty);
      expect(find.byType(IndividualEventPage), findsOneWidget);
    });

    testWidgets('signed in, Register opens the form with the questions',
        (tester) async {
      api.on('GET', '/events/info/7', eventInfo(hasFee: true));
      final h = await _pump(tester);

      await tester.tap(find.widgetWithText(MoaButton, 'REGISTER NOW'));
      await _settle(tester);
      expect(h.went.single.$1, '/events/7/register');
      final extra = h.went.single.$2 as Map;
      expect(extra['hasFee'], isTrue);
      expect(extra['isOnline'], isFalse);
    });
  });

  group('a paid online event', () {
    for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
      testWidgets('on ${platform.name}', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        api.on('GET', '/events/info/7',
            eventInfo(hasFee: true, isOnline: true));
        await _pump(tester);

        if (platform == TargetPlatform.iOS) {
          expect(find.byKey(IosSaleBlockedNotice.noticeKey), findsOneWidget);
          expect(find.text(iosOnlineSaleBlockedMessage), findsOneWidget);
          expect(find.text('REGISTER NOW'), findsNothing);
          // No way to buy it elsewhere either.
          expect(find.textContaining('website'), findsNothing);
        } else {
          expect(find.byKey(IosSaleBlockedNotice.noticeKey), findsNothing);
          expect(find.text('REGISTER NOW'), findsOneWidget);
        }
        debugDefaultTargetPlatformOverride = null;
      });

      testWidgets('awaiting payment, on ${platform.name}', (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        api.on(
            'GET',
            '/events/info/7',
            eventInfo(
                hasFee: true,
                isOnline: true,
                registered: true,
                isPaid: false,
                registrationId: 'reg-1'));
        await _pump(tester);

        if (platform == TargetPlatform.iOS) {
          expect(find.text(iosOnlineSaleBlockedMessage), findsOneWidget);
          expect(find.text('FINISH PAYMENT'), findsNothing);
        } else {
          expect(find.text('FINISH PAYMENT'), findsOneWidget);
        }
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('an in-person paid event is sold on iOS as before',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      api.on('GET', '/events/info/7', eventInfo(hasFee: true));
      await _pump(tester);

      expect(find.byKey(IosSaleBlockedNotice.noticeKey), findsNothing);
      expect(find.text('REGISTER NOW'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('a free online event is open on iOS as before',
        (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      api.on('GET', '/events/info/7', eventInfo(isOnline: true));
      await _pump(tester);

      expect(find.byKey(IosSaleBlockedNotice.noticeKey), findsNothing);
      expect(find.text('REGISTER NOW'), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('Add to calendar', () {
    testWidgets('goes to the phone\'s calendar with the event filled in',
        (tester) async {
      api.on('GET', '/events/info/7', eventInfo());
      final h = await _pump(tester);

      await tester.ensureVisible(find.bySemanticsLabel(RegExp('^Add to calendar')));
      await tester.tap(find.bySemanticsLabel(RegExp('^Add to calendar')));
      await _settle(tester);
      final entry = h.calendar.single;
      expect(entry.title, 'Hack Night');
      expect(entry.location, 'CET');
      expect(entry.end.difference(entry.start), const Duration(minutes: 150));
      expect(entry.description, contains('https://myotherapp.in/events/hack-night'));
      expect(h.opened, isEmpty);
    });

    testWidgets('with no calendar app, Google Calendar opens instead',
        (tester) async {
      api.on('GET', '/events/info/7', eventInfo());
      final h = await _pump(tester, calendarOpens: false);

      await tester.ensureVisible(find.bySemanticsLabel(RegExp('^Add to calendar')));
      await tester.tap(find.bySemanticsLabel(RegExp('^Add to calendar')));
      await _settle(tester);
      expect(h.opened.single.host, 'calendar.google.com');
    });

    testWidgets('is not offered once the event is over', (tester) async {
      api.on('GET', '/events/info/7',
          eventInfo(start: '2020-01-01T10:00:00Z'));
      await _pump(tester);
      expect(find.bySemanticsLabel(RegExp('^Add to calendar')), findsNothing);
    });
  });

  group('opened by slug', () {
    testWidgets('reads the event by slug, then uses its id', (tester) async {
      api
        ..on('GET', '/events/info/hack-night', eventInfo())
        ..on('GET', '/discover/events/hack-night', discoverEventPage());
      await _pump(tester, ref: 'hack-night');

      expect(find.text('Hack Night'), findsWidgets);
      expect(find.text('Ananya Iyer'), findsOneWidget);
      expect(api.sent('GET', '/events/7/agenda'), hasLength(1));
      expect(api.sent('GET', '/events/7/live'), hasLength(1));
      expect(api.sent('GET', '/events/info/0'), isEmpty);
    });
  });

  group('your team', () {
    testWidgets('registered for an event with a competition: the way in',
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo(registered: true, isPaid: true))
        ..on('GET', '/events/7/competition/leaderboard',
            {'event_id': 7, 'enabled': true, 'public': false, 'rows': []});
      final h = await _pump(tester);

      await _tap(tester, find.byKey(CompetitionEntryCard.entryKey));
      expect(h.went.single.$1, '/events/7/compete');
    });

    testWidgets('no competition, no way in', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo(registered: true, isPaid: true))
        ..on('GET', '/events/7/competition/leaderboard',
            {'event_id': 7, 'enabled': false, 'public': false, 'rows': []});
      await _pump(tester);
      expect(find.byKey(CompetitionEntryCard.entryKey), findsNothing);
    });

    testWidgets('not registered: no way in, and nothing asked',
        (tester) async {
      api.on('GET', '/events/info/7', eventInfo());
      await _pump(tester);
      expect(find.byKey(CompetitionEntryCard.entryKey), findsNothing);
      expect(api.sent('GET', '/events/7/competition/leaderboard'), isEmpty);
    });
  });

  group('the feedback survey', () {
    testWidgets('after attending, with the link: opens it here',
        (tester) async {
      api.on(
          'GET',
          '/events/info/7',
          eventInfo(
              registered: true,
              attended: true,
              start: '2020-01-01T10:00:00Z',
              extra: {
                'feedback_url':
                    'https://myotherapp.in/feedback/7/reg-1?k=abc.def',
              }));
      final h = await _pump(tester);

      await _tap(tester, find.widgetWithText(FilledButton, 'Share feedback'));
      expect(h.went.single.$1, '/feedback/7/reg-1?k=abc.def');
    });

    testWidgets('after attending, without a link: where to find it',
        (tester) async {
      api.on(
          'GET',
          '/events/info/7',
          eventInfo(
              registered: true,
              attended: true,
              start: '2020-01-01T10:00:00Z'));
      await _pump(tester);

      expect(find.byKey(FeedbackEntryCard.entryKey), findsOneWidget);
      expect(find.textContaining('by email after the event'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Share feedback'), findsNothing);
    });

    testWidgets('not attended: no survey', (tester) async {
      api.on('GET', '/events/info/7', eventInfo());
      await _pump(tester);
      expect(find.byKey(FeedbackEntryCard.entryKey), findsNothing);
    });
  });

  group('the event\'s sponsors and partners', () {
    Map<String, dynamic> withBackers() => {
          ...discoverEventPage(),
          'sponsors': [
            {
              'id': 11,
              'kind': 'sponsor',
              'name': 'Kinetic Labs',
              'label': 'Title sponsor',
              'link': 'https://kinetic.example/fest',
              'logo': null,
            },
            {'id': 12, 'kind': 'sponsor', 'name': 'Arc Foundry'},
          ],
          'partners': [
            {
              'id': 21,
              'kind': 'partner',
              'name': 'Radio City',
              'label': 'Media partner',
            },
          ],
        };

    testWidgets('a Sponsors section then a Partners one, after the agenda, '
        'each logo whole in a square tile', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', withBackers())
        ..on('GET', '/events/7/agenda', {
          'timezone': 'Asia/Kolkata',
          'items': [
            {'id': 1, 'starts_at': '2030-12-01T10:00:00Z', 'title': 'Doors open'},
          ],
        });
      final h = await _pump(tester);

      expect(find.text('Sponsors'), findsOneWidget);
      expect(find.text('Partner'), findsOneWidget);
      expect(find.text('Title sponsor'), findsOneWidget);
      expect(find.text('Media partner'), findsOneWidget);
      // Figma E1's sections first; sponsors and partners after Need help?.
      final tops = ['Agenda', 'Venue', 'Sponsors', 'Partner']
          .map((t) => tester.getTopLeft(find.text(t)).dy)
          .toList();
      expect(tops, orderedEquals([...tops]..sort()));

      // Square, whatever the logo's shape; the initials without one.
      final tile = tester.getSize(find.descendant(
          of: find.byKey(const ValueKey('backer-sponsor-11')),
          matching: find.byKey(const ValueKey('backer-logo-tile'))));
      expect(tile.width, tile.height);
      expect(find.text('KL'), findsOneWidget);

      // A tile with a link opens it; one without stays still.
      await _tap(tester, find.text('Kinetic Labs'));
      expect(h.opened.single.toString(), 'https://kinetic.example/fest');
      await _tap(tester, find.text('Arc Foundry'));
      expect(h.opened, hasLength(1));
    });

    testWidgets('neither section from an API without them', (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', discoverEventPage());
      await _pump(tester);

      expect(find.byKey(const ValueKey('event-sponsors')), findsNothing);
      expect(find.byKey(const ValueKey('event-partners')), findsNothing);
      expect(find.text('Sponsors'), findsNothing);
    });
  });

  // Co-hosted events (feature-register cohosts-contract.md §8, §11): the
  // host stays the event's club; the clubs that accepted come as `cohosts`.
  group('a co-hosted event', () {
    const robotics = {
      'club_id': 9,
      'name': 'Robotics Club',
      'slug': 'robotics-club',
      'logo': {'thumbnail': null},
    };
    const quiz = {
      'club_id': 12,
      'name': 'Quiz Club',
      'slug': 'quiz-club',
      'logo': null,
    };

    String hostedBy(WidgetTester tester) => tester
        .widget<Text>(find.byKey(HostedByLine.namesKey))
        .textSpan!
        .toPlainText();

    testWidgets('"Hosted by Tinkerhub and Robotics Club" under the title, '
        "each name opening that club's page", (tester) async {
      api
        ..on('GET', '/events/info/7',
            eventInfo(extra: {'cohosts': [robotics], 'viewer_role': null}))
        ..on('GET', '/discover/events/7', discoverEventPage());
      final h = await _pump(tester);

      expect(hostedBy(tester), 'Hosted by Tinkerhub and Robotics Club');
      // The host's logo first, then the co-host's.
      expect(find.byKey(ClubLogoStack.logoKey(0)), findsOneWidget);
      expect(find.byKey(ClubLogoStack.logoKey(1)), findsOneWidget);
      expect(find.byKey(ClubLogoStack.logoKey(2)), findsNothing);
      final title = tester.getTopLeft(find.text('Hack Night').first).dy;
      expect(tester.getTopLeft(find.byKey(HostedByLine.lineKey)).dy,
          greaterThan(title));
      await tester.ensureVisible(find.byKey(HostedByLine.lineKey));
      await tester.pump();

      await tester.tapOnText(find.textRange.ofSubstring('Robotics Club'));
      await _settle(tester);
      expect(h.went.single.$1, '/clubs/9');
      expect((h.went.single.$2 as Map)['clubSlug'], 'robotics-club');
    });

    testWidgets("the host's name opens the host", (tester) async {
      api
        ..on('GET', '/events/info/7',
            eventInfo(extra: {'cohosts': [robotics, quiz]}))
        ..on('GET', '/discover/events/7', discoverEventPage());
      final h = await _pump(tester);

      expect(hostedBy(tester),
          'Hosted by Tinkerhub, Robotics Club and Quiz Club');
      await tester.tapOnText(find.textRange.ofSubstring('Tinkerhub',
          descendentOf: find.byKey(HostedByLine.namesKey)));
      await _settle(tester);
      expect(h.went.single.$1, '/clubs/3');
    });

    testWidgets("the website page's co-hosts, when /events/info has none",
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7', {
          ...discoverEventPage(),
          'cohosts': [
            {...quiz, 'logo': 'https://media.example/quiz.png'},
          ],
        });
      await _pump(tester);

      expect(hostedBy(tester), 'Hosted by Tinkerhub and Quiz Club');
    });

    testWidgets("the club's team is the host's, not a second \"Hosted by\"",
        (tester) async {
      api
        ..on('GET', '/events/info/7',
            eventInfo(extra: {'cohosts': [robotics]}))
        ..on('GET', '/discover/events/7',
            discoverEventPage(teamSource: 'club'));
      await _pump(tester);

      expect(find.text('The team at Tinkerhub'), findsOneWidget);
      expect(find.text('Hosted by Tinkerhub'), findsNothing);
    });

    testWidgets('an older server: the club beside the title, as before',
        (tester) async {
      api
        ..on('GET', '/events/info/7', eventInfo())
        ..on('GET', '/discover/events/7',
            discoverEventPage(teamSource: 'club'));
      final h = await _pump(tester);

      expect(find.byKey(HostedByLine.lineKey), findsNothing);
      expect(find.byKey(const ValueKey('event-title-cohosted')), findsNothing);
      expect(find.text('1.2K followers'), findsOneWidget);
      expect(find.text('Hosted by Tinkerhub'), findsOneWidget);
      await _tap(tester, find.text('Tinkerhub').first);
      expect(h.went.single.$1, '/clubs/3');
    });
  });
}

/// The `from` a sign-in location carries.
String? signInLocationFrom(String location) =>
    Uri.parse(location).queryParameters['from'];
