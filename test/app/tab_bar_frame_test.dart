import 'package:finnet/app/router/app_router.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/discover/presentation/discover_routes.dart';
import 'package:finnet/features/main/presentation/pages/main_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

// Find events, the clubs and the topics draw the tab bar (Figma X3, X5-X8)
// while staying over the tabs: a push from any page shows them on top, and
// their links are what they were.
void main() {
  GoRouter build() {
    final rootKey = GlobalKey<NavigatorState>();
    return GoRouter(navigatorKey: rootKey, initialLocation: '/', routes: [
      ShellRoute(
        builder: (context, state, child) =>
            Scaffold(body: child, bottomNavigationBar: const Text('SHELL BAR')),
        routes: [
          GoRoute(path: '/events', builder: (c, s) => const Text('TICKETS')),
          GoRoute(path: '/', builder: (c, s) => const Text('HOME'), routes: [
            ...overHome(rootKey, [
              GoRoute(path: '/discover/events', name: 'findEvents', builder: (c, s) => const Text('FIND')),
              GoRoute(path: '/discover/threads', name: 'threadsFeed', builder: (c, s) => const Text('POSTS')),
            ], withTabBar: discoverRoutesWithTabBar),
            GoRoute(
                path: 'events/:id',
                parentNavigatorKey: rootKey,
                builder: (c, s) => const Scaffold(body: Text('EVENT'))),
          ]),
        ],
      ),
    ]);
  }

  Future<GoRouter> pump(WidgetTester tester) async {
    final router = build();
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp.router(theme: MoaTheme.light(), routerConfig: router),
    ));
    return router;
  }

  test('the framed routes are discover routes', () {
    final names = <String?>{};
    void walk(List<RouteBase> routes) {
      for (final r in routes) {
        if (r is GoRoute) names.add(r.name);
        walk(r.routes);
      }
    }

    walk(discoverRoutes);
    expect(names, containsAll(discoverRoutesWithTabBar));
    expect(discoverRoutesWithTabBar, isNot(contains('threadsFeed')));
  });

  testWidgets('Find events from an event page opens on top, with the bar',
      (tester) async {
    final router = await pump(tester);
    router.push('/events/1');
    await tester.pumpAndSettle();
    router.push('/discover/events');
    await tester.pumpAndSettle();

    expect(find.text('FIND').hitTestable(), findsOneWidget);
    expect(find.byType(TabBarFrame), findsOneWidget);
    final bar = tester.widget<MoaTabBar>(find.byType(MoaTabBar));
    expect(bar.current, MoaTab.explore);

    // Back is the event page again.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('EVENT').hitTestable(), findsOneWidget);
  });

  testWidgets('a link opens it over Home; a tab tap goes to that tab',
      (tester) async {
    final router = await pump(tester);
    router.go('/discover/events?when=today');
    await tester.pumpAndSettle();
    expect(find.text('FIND').hitTestable(), findsOneWidget);

    await tester.tap(find.text('Tickets'));
    await tester.pumpAndSettle();
    expect(router.routerDelegate.currentConfiguration.uri.path, '/events');
    expect(find.text('TICKETS').hitTestable(), findsOneWidget);
    expect(find.byType(TabBarFrame), findsNothing);
  });

  testWidgets('the posts feed has no frame (no Figma frame of its own)',
      (tester) async {
    final router = await pump(tester);
    router.go('/discover/threads');
    await tester.pumpAndSettle();
    expect(find.text('POSTS').hitTestable(), findsOneWidget);
    expect(find.byType(TabBarFrame), findsNothing);
  });
}
