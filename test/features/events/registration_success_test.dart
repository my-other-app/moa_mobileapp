// Figma E8 "Woohoo! You're officially in!": the screen a registration ends
// on; View ticket opens the ticket in place of itself.

import 'package:finnet/app/router/app_router.dart';
import 'package:finnet/features/auth/presentation/pages/reg_successfull_page.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/events/presentation/pages/ticket_view_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'events_fakes.dart';

/// A screen the success page is opened over, so where Back leads can be
/// seen.
Future<void> _openOver(WidgetTester tester, RegSuccessfullPage page) async {
  tester.view
    ..physicalSize = const Size(800, 2400)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(child: MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: TextButton(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => page)),
          child: const Text('the form'),
        ),
      ),
    ),
  )));
  await tester.tap(find.text('the form'));
  // The page's own entrance.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// "View ticket", and through the ticket's entrance.
Future<void> _viewTicket(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('done-view-ticket')));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

const _heading = 'Woohoo! You’re officially in!';

/// An auth state set by hand, without the real notifier's storage read.
class _FakeAuth extends StateNotifier<AuthState> implements AuthStateNotifier {
  _FakeAuth(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} not needed here');
}

void main() {
  setUp(useFakeApi);

  testWidgets('says they are in, with the ticket and where it was emailed',
      (tester) async {
    await _openOver(
        tester,
        const RegSuccessfullPage(
          ticketId: 'T-1',
          eventName: 'Hack',
          fullName: 'Asha Menon',
          ticketType: 'Student pass',
          email: 'asha@example.com',
          paid: '₹499',
        ));

    expect(find.text(_heading), findsOneWidget);
    expect(find.text('We’ve emailed the ticket to asha@example.com too.'), findsOneWidget);
    expect(find.text('Student pass'), findsOneWidget);
    expect(find.text('Asha Menon'), findsOneWidget);
    expect(find.text('₹499'), findsOneWidget);
    // Figma E8: it waits for "View ticket" (no moving on by itself).
    await tester.pump(const Duration(seconds: 4));
    expect(find.byType(TicketViewPage), findsNothing);
  });

  testWidgets(
      'View ticket puts the ticket in its place: the event, its date and the '
      'holder', (tester) async {
    await _openOver(
      tester,
      const RegSuccessfullPage(
        ticketId: 'T-1',
        eventName: 'Hack Night',
        eventId: 7,
        eventDateTime: '2030-12-01T10:00:00Z',
        fullName: 'Asha Menon',
      ),
    );
    await _viewTicket(tester);

    final ticket = tester.widget<TicketViewPage>(find.byType(TicketViewPage));
    expect(ticket.ticketId, 'T-1');
    expect(ticket.eventName, 'Hack Night');
    // In the phone's time: the ticket shows its hour and day.
    expect(ticket.eventDateTime!.toUtc(), DateTime.utc(2030, 12, 1, 10));
    expect(ticket.eventDateTime!.isUtc, isFalse);
    expect(ticket.ticketHolderName, 'Asha Menon');
    expect(find.text(_heading), findsNothing);
  });

  testWidgets('Back from the ticket leads past the success screen, not to it',
      (tester) async {
    await _openOver(tester, const RegSuccessfullPage(ticketId: 'T-1'));
    await _viewTicket(tester);
    expect(find.byType(TicketViewPage), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('the form'), findsOneWidget);
    expect(find.text(_heading), findsNothing);
    expect(find.byType(TicketViewPage), findsNothing);
  });

  testWidgets(
      'without a name or a readable date, the ticket still opens: "Event", '
      'and no date', (tester) async {
    await _openOver(
      tester,
      const RegSuccessfullPage(ticketId: 'T-1', eventDateTime: 'soon'),
    );
    await _viewTicket(tester);

    final ticket = tester.widget<TicketViewPage>(find.byType(TicketViewPage));
    expect(ticket.eventName, 'Event');
    expect(ticket.eventDateTime, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      "the app's /events/registration-success hands the form's answer to "
      'the screen', (tester) async {
    final container = ProviderContainer(overrides: [
      authStateProvider.overrideWith((ref) => _FakeAuth(
          const AuthState(accessToken: 'token', isInitialized: true))),
      routerObserversProvider.overrideWithValue(const []),
    ]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(const SizedBox());
    final context = tester.element(find.byType(SizedBox));

    // What the registration form passes, from the server's answer.
    final matches = router.configuration.findMatch(
      Uri.parse('/events/registration-success'),
      extra: const {
        'ticketId': 'T-1',
        'eventName': 'Hack Night',
        'eventId': 7,
        'eventDateTime': '2030-12-01T10:00:00Z',
        'fullName': 'Asha Menon',
      },
    );
    final leaf = matches.matches.last;
    // The shell's match holds the route under My events.
    final match = leaf is ShellRouteMatch ? leaf.matches.last : leaf;
    final route = match.route as GoRoute;
    expect(route.name, AppRoutes.eventRegistrationSuccess);

    final page = route.builder!(
        context, match.buildState(router.configuration, matches));
    expect(
        page,
        isA<RegSuccessfullPage>()
            .having((p) => p.ticketId, 'ticketId', 'T-1')
            .having((p) => p.eventName, 'eventName', 'Hack Night')
            .having((p) => p.eventId, 'eventId', 7)
            .having((p) => p.eventDateTime, 'eventDateTime',
                '2030-12-01T10:00:00Z')
            .having((p) => p.fullName, 'fullName', 'Asha Menon'));
  });
}
