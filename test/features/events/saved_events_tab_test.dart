import 'package:finnet/features/events/presentation/pages/saved_events_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'events_fakes.dart';

Map<String, dynamic> _row(int id, String name) => {
      'saved_at': '2026-12-01T10:00:00Z',
      'event': {
        'id': id,
        'name': name,
        'slug': 'e-$id',
        'event_datetime': '2030-12-01T10:00:00Z',
        'location_name': 'CET',
        'is_online': false,
        'has_fee': false,
        'club': {'name': 'Tinkerhub'},
      },
    };

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: Scaffold(body: SavedEventsTab()))));
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  late RouteAdapter api;
  setUp(() => api = useFakeApi());

  testWidgets('saved events as rows; the bookmark unsaves', (tester) async {
    api
      ..on('GET', '/user/saved-events', {
        'items': [_row(1, 'Hack Night'), _row(2, 'Flutter Forward')],
        'next': null,
      })
      ..on('DELETE', '/events/1/save', {'saved': false});
    await _pump(tester);

    expect(find.text('Hack Night', findRichText: true), findsOneWidget);
    expect(find.text('Flutter Forward', findRichText: true), findsOneWidget);
    await tester.tap(find.descendant(of: find.byKey(const ValueKey('saved-row-1')), matching: find.byType(GestureDetector)).last);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(api.sent('DELETE', '/events/1/save'), hasLength(1));
    expect(find.text('Hack Night', findRichText: true), findsNothing);
  });

  testWidgets('a server without saved events says so', (tester) async {
    api.on('GET', '/user/saved-events', {'detail': 'Not Found'}, status: 404);
    await _pump(tester);
    expect(find.byKey(SavedEventsTab.emptyKey), findsOneWidget);
    expect(find.text('Saving events comes with the next update.'), findsOneWidget);
  });
}
