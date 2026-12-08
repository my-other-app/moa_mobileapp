import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finnet/core/network/interceptors/error_interceptor.dart';
import 'package:finnet/core/services/notification_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _Answer implements HttpClientAdapter {
  _Answer(this.status);

  final int status;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(status == 204 ? '' : '{"message":"x"}', status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        });
  }

  @override
  void close({bool force = false}) {}
}

({Dio dio, _Answer adapter}) _server(int status) {
  final adapter = _Answer(status);
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
    ..httpClientAdapter = adapter
    ..interceptors.add(ErrorInterceptor());
  return (dio: dio, adapter: adapter);
}

void main() {
  test('a tapped push with a push_id: POST /notifications/push-opened', () async {
    final s = _server(204);
    await reportPushOpened(s.dio, {'push_id': ' b-42 ', 'type': 'admin'});
    final request = s.adapter.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/v1/notifications/push-opened');
    expect(request.data, {'push_id': 'b-42'});
  });

  test('no push_id (a personal push): nothing is sent', () async {
    final s = _server(204);
    await reportPushOpened(s.dio, {'type': 'ticket'});
    await reportPushOpened(s.dio, null);
    expect(s.adapter.requests, isEmpty);
  });

  test('an older server (404) or an error: ignored, never throws', () async {
    for (final status in [404, 405, 500]) {
      final s = _server(status);
      await reportPushOpened(s.dio, {'push_id': 'b-1'});
      expect(s.adapter.requests, hasLength(1));
    }
  });
}
