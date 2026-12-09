import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finnet/core/network/interceptors/error_interceptor.dart';
import 'package:finnet/features/clubs/data/club_list_actions.dart';
import 'package:finnet/features/home/data/following_feed_repository.dart';
import 'package:finnet/features/home/presentation/redesign/following_feed_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Answer implements HttpClientAdapter {
  _Answer(this.status, this.body);
  final int status;
  final Object body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async {
    requests.add(o);
    return ResponseBody.fromString(jsonEncode(body), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

FollowingFeedRepository _repo(_Answer a) => FollowingFeedRepository(Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
  ..httpClientAdapter = a
  ..interceptors.add(ErrorInterceptor()));

const _page = {
  'items': [
    {
      'kind': 'event',
      'created_at': '2026-12-09T10:00:00Z',
      'event': {'id': 5, 'name': 'Hack Night', 'club': {'id': 1, 'name': 'Tinkerhub'}},
    },
    {
      'kind': 'post',
      'created_at': '2026-12-09T09:00:00Z',
      'post': {
        'id': 'p1',
        'body': 'Doors open at 9\nBring your laptop.',
        'club': {'id': 1, 'name': 'Tinkerhub'},
        'created_at': '2026-12-09T09:00:00Z',
      },
    },
  ],
  'limit': 20,
  'next_cursor': 'c2',
};

void main() {
  test('one page of the merged feed, in the server\'s order, with its cursor', () async {
    final a = _Answer(200, _page);
    final p = await _repo(a).page();
    expect(p.items.first, isA<FollowingEvent>());
    expect(p.items.last, isA<FollowingPost>());
    expect(p.next, 'c2');
    expect(a.requests.single.path, '/threads/feed/following');
    expect(a.requests.single.queryParameters, {'limit': 20});
  });

  test('an older server (bare 404): unsupported', () {
    expect(_repo(_Answer(404, {'detail': 'Not Found'})).page(), throwsA(isA<FollowingFeedUnsupported>()));
  });

  testWidgets('the page draws the merged feed', (tester) async {
    tester.view.physicalSize = const Size(393, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        followingFeedRepositoryProvider.overrideWithValue(_repo(_Answer(200, {..._page, 'next_cursor': null}))),
        followedClubsProvider.overrideWith((ref) async => const []),
      ],
      child: const MaterialApp(home: Scaffold(body: FollowingFeedPage())),
    ));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.byKey(const ValueKey('following-event-5')), findsOneWidget);
    expect(find.byKey(const ValueKey('following-post-p1')), findsOneWidget);
  });
}
