import 'package:finnet/core/error/either.dart';
import 'package:finnet/features/network/domain/network_links.dart';
import 'package:finnet/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:finnet/features/profile/domain/entities/profile_entity.dart';
import 'package:finnet/features/profile/domain/repositories/profile_repository.dart';
import 'package:finnet/features/profile/presentation/pages/profile_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../events/events_fakes.dart';
import '../network/network_fixtures.dart';

class _Profiles implements ProfileRepository {
  _Profiles(this.profile);

  final UserProfile profile;

  @override
  Future<Result<UserProfile>> getMyProfile() async => Either.right(profile);

  @override
  Future<UserProfile?> getSavedProfile() async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} not needed here');
}

UserProfile _me({Organization? organization, int? year, int? eventsAttended}) => UserProfile(
      id: '7',
      fullName: 'Asha Menon',
      email: 'asha@example.com',
      organization: organization,
      year: year,
      eventsAttended: eventsAttended,
    );

Future<void> _pump(WidgetTester tester, UserProfile profile) async {
  tester.view.physicalSize = const Size(402 * 3, 874 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => const ProfilePage()),
    GoRoute(
      path: editPublicProfileLocation,
      builder: (_, __) => const Scaffold(body: Text('public profile editor')),
    ),
    GoRoute(
      path: publicPrivacyLocation,
      builder: (_, __) => const Scaffold(body: Text('public privacy')),
    ),
    GoRoute(
      path: '/volunteer/scanner/:id',
      builder: (_, s) => Scaffold(body: Text('door ${s.pathParameters['id']} ${(s.extra as Map?)?['eventName']}')),
    ),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(_Profiles(profile))
    ],
    child: MaterialApp.router(routerConfig: router),
  ));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  group('P1', () {
    testWidgets('the lime banner opens P4 (My QR lives there)', (tester) async {
      useFakeApi().on('GET', '/me/profile', myProfileJson(score: 60));
      await _pump(tester, _me());

      expect(find.byKey(ProfilePage.pictureKey), findsOneWidget);
      expect(find.text('See how others see your profile'), findsOneWidget);
      await tester.tap(find.byKey(ProfilePage.publicProfileKey));
      await tester.pumpAndSettle();
      expect(find.text('public privacy'), findsOneWidget);
    });

    testWidgets('the rows; no Door mode without a door today', (tester) async {
      useFakeApi().on('GET', '/events/volunteer/door-today', {'items': <Object>[]});
      await _pump(tester, _me());

      for (final t in ['Edit profile', 'My certificates', 'My badges', 'Notifications', 'Settings',
          'Help & support', 'Log out']) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
      expect(find.byKey(ProfilePage.doorKey), findsNothing);
      // Moved: My QR (into the public profile), Verify (into certificates),
      // Speakers I follow (Community).
      expect(find.text('My QR'), findsNothing);
      expect(find.text('Verify a Certificate'), findsNothing);
      expect(find.text('Speakers I Follow'), findsNothing);
    });

    testWidgets('volunteering at a door today: Door mode opens its scanner', (tester) async {
      useFakeApi().on('GET', '/events/volunteer/door-today', {
        'items': [
          {'event_id': 41, 'name': 'Build with AI', 'slug': 'build-with-ai', 'club': {'name': 'GDG'}},
        ],
      });
      await _pump(tester, _me());

      expect(find.text('Door mode'), findsOneWidget);
      expect(find.text('You’re volunteering at Build with AI today'), findsOneWidget);
      await tester.ensureVisible(find.byKey(ProfilePage.doorKey));
      await tester.tap(find.byKey(ProfilePage.doorKey));
      await tester.pumpAndSettle();
      expect(find.text('door 41 Build with AI'), findsOneWidget);
    });

    testWidgets('Events tile: the count, or a dash when the server does not say', (tester) async {
      useFakeApi();
      await _pump(tester, _me(eventsAttended: 12));
      expect(find.text('12'), findsOneWidget);
    });

    testWidgets('Events tile without events_attended: a dash', (tester) async {
      useFakeApi();
      await _pump(tester, _me());
      expect(find.text('–'), findsNWidgets(3)); // certificates and badges not read either
    });
  });

  group('the name block', () {
    testWidgets('no organisation: no empty line under the name', (tester) async {
      useFakeApi();
      await _pump(tester, _me());

      expect(find.text('Asha Menon'), findsOneWidget);
      expect(find.text(''), findsNothing);
    });

    testWidgets('an organisation of only spaces counts as none', (tester) async {
      useFakeApi();
      await _pump(tester, _me(organization: const Organization(id: 1, name: '   ')));

      expect(find.text(''), findsNothing);
      expect(find.text('   '), findsNothing);
    });

    testWidgets('an organisation and the year: "College · 3rd year"', (tester) async {
      useFakeApi();
      await _pump(tester, _me(organization: const Organization(id: 1, name: 'CET Trivandrum'), year: 3));

      expect(find.text('CET Trivandrum · 3rd year'), findsOneWidget);
    });
  });

  test('lines', () {
    expect(certificatesLine(null, 0), isNull);
    expect(certificatesLine(0, 0), 'None yet');
    expect(certificatesLine(1, 0), '1 certificate');
    expect(certificatesLine(4, 2), '4 certificates · 2 pinned');
    expect(badgesLine(6, 15), '6 of 15 earned');
    expect(badgesLine(6, 6), '6 earned');
  });
}
