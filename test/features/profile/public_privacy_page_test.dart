// P4 Public profile & privacy: the stranger's card, the switches and what
// each sends; the card opens the full editor, the bar My QR.
import 'package:finnet/features/network/domain/network_links.dart';
import 'package:finnet/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:finnet/features/profile/presentation/pages/public_privacy_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../events/events_fakes.dart';
import '../network/network_fixtures.dart';

Future<void> _pump(WidgetTester tester) async {
  tester.view
    ..physicalSize = const Size(1179, 2625)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final router = GoRouter(routes: [
    GoRoute(path: '/', builder: (_, __) => const PublicPrivacyPage()),
    GoRoute(path: editPublicProfileLocation, builder: (_, __) => const Scaffold(body: Text('the editor'))),
    GoRoute(path: myQrLocation, builder: (_, __) => const Scaffold(body: Text('my qr'))),
  ]);
  await tester.pumpWidget(ProviderScope(
    overrides: [profileRepositoryProvider.overrideWithValue(FakeProfileRepository())],
    child: MaterialApp.router(routerConfig: router),
  ));
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  late RouteAdapter api;
  setUp(() => api = useFakeApi()..on('GET', '/me/profile', myProfileJson()));

  testWidgets('the card and the switches as the settings say', (tester) async {
    await _pump(tester);
    expect(find.text('HOW OTHERS SEE YOU'), findsOneWidget);
    expect(find.text('Asha Menon'), findsOneWidget);
    expect(find.text('Events attended are hidden'), findsOneWidget);
    for (final t in ['College', 'Badges', 'Events I attended', 'Let people add me by QR']) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
  });

  testWidgets('College off hides the org to all but them; Events on sends show_events', (tester) async {
    api
      ..on('PATCH', '/me/profile', myProfileJson())
      ..on('PATCH', '/me/profile', myProfileJson());
    await _pump(tester);

    await tester.tap(find.byKey(PublicPrivacyPage.collegeKey));
    await tester.pumpAndSettle();
    final first = api.sent('PATCH', '/me/profile').first.data as Map;
    expect((first['visibility'] as Map)['org'], 'me');
    expect((first['visibility'] as Map)['projects'], 'met', reason: 'the rest kept');

    await tester.tap(find.byKey(PublicPrivacyPage.eventsKey));
    await tester.pumpAndSettle();
    expect(api.sent('PATCH', '/me/profile').last.data, {'show_events': true});
  });

  testWidgets('the card opens the editor; the bar opens My QR', (tester) async {
    await _pump(tester);
    await tester.tap(find.byKey(PublicPrivacyPage.cardKey));
    await tester.pumpAndSettle();
    expect(find.text('the editor'), findsOneWidget);
    Navigator.of(tester.element(find.text('the editor'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(PublicPrivacyPage.qrKey));
    await tester.pumpAndSettle();
    expect(find.text('my qr'), findsOneWidget);
  });
}
