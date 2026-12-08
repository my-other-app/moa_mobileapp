import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finnet/core/network/interceptors/error_interceptor.dart';
import 'package:finnet/features/events/data/saved_events_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _Answer implements HttpClientAdapter {
  _Answer(this.status, [this.body]);

  final int status;
  final Object? body;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(jsonEncode(body ?? {'detail': 'Not Found'}), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

({SavedEventsRepository repo, _Answer adapter}) _server(int status, [Object? body]) {
  final adapter = _Answer(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorInterceptor());
  return (repo: SavedEventsRepository(dio), adapter: adapter);
}

void main() {
  test('save: PUT /events/{id}/save', () async {
    final s = _server(204, '');
    expect(await s.repo.save(42), isTrue);
    expect(s.adapter.requests.single.method, 'PUT');
    expect(s.adapter.requests.single.path, '/events/42/save');
  });

  test('a server without the routes: save is false, the list unsupported, ids null', () async {
    expect(await _server(404).repo.save(1), isFalse);
    expect(await _server(405).repo.unsave(1), isFalse);
    expect(await _server(404).repo.savedAmong([1, 2]), isNull);
    expect(() => _server(404).repo.page(), throwsA(isA<SavedEventsUnsupported>()));
  });

  test('ids repeat the event_ids parameter and read "saved"', () async {
    final s = _server(200, {
      'saved': [2]
    });
    expect(await s.repo.savedAmong([1, 2]), {2});
    expect(s.adapter.requests.single.uri.query, 'event_ids=1&event_ids=2');
  });

  test('the list reads items and the keyset cursor', () async {
    final s = _server(200, {
      'items': [
        {
          'event': {
            'id': 7,
            'name': 'Hack Night',
            'event_datetime': '2026-12-12T09:00:00Z',
            'club': {'name': 'GDG', 'slug': 'gdg'}
          },
          'saved_at': '2026-12-01T10:00:00Z'
        }
      ],
      'next': 'c2'
    });
    final page = await s.repo.page(after: 'c1');
    expect(page.items.single.name, 'Hack Night');
    expect(page.items.single.clubName, 'GDG');
    expect(page.next, 'c2');
    expect(s.adapter.requests.single.queryParameters['after'], 'c1');
  });
}
