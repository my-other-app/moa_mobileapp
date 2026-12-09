import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finnet/core/network/interceptors/error_interceptor.dart';
import 'package:finnet/features/profile/data/models/profile_models.dart';
import 'package:finnet/features/profile/data/privacy_repository.dart';
import 'package:flutter_test/flutter_test.dart';

class _Answer implements HttpClientAdapter {
  _Answer(this.status, [this.body]);
  final int status;
  final Object? body;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async {
    requests.add(o);
    return ResponseBody.fromString(jsonEncode(body ?? {'detail': 'Not Found'}), status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

({PrivacyRepository repo, _Answer a}) _server(int status, [Object? body]) {
  final a = _Answer(status, body);
  final dio = Dio(BaseOptions(baseUrl: 'https://example.test/api/v1'))
    ..httpClientAdapter = a
    ..interceptors.add(ErrorInterceptor());
  return (repo: PrivacyRepository(dio), a: a);
}

void main() {
  test('leaderboard opt-out: PATCH /user/preferences, the server\'s value back', () async {
    final s = _server(200, {'leaderboard_hidden': true});
    expect(await s.repo.setLeaderboardHidden(true), isTrue);
    expect(s.a.requests.single.method, 'PATCH');
    expect(s.a.requests.single.path, '/user/preferences');
    expect(s.a.requests.single.data, {'leaderboard_hidden': true});
  });

  test('data exports: the list, a request, a link; refusals and an older server', () async {
    final list = _server(200, {
      'items': [
        {'id': 'a1', 'status': 'ready', 'requested_at': '2026-12-09T10:00:00Z'},
        {'id': 'a0', 'status': 'expired'},
      ]
    });
    final items = await list.repo.exports();
    expect(items.map((x) => x.id), ['a1', 'a0']);
    expect(items.first.ready, isTrue);

    final link = _server(200, {'url': 'https://files.test/x.gz', 'expires_in': 600});
    final got = await link.repo.downloadLink('a1');
    expect(got.url.host, 'files.test');
    expect(link.a.requests.single.path, '/user/data-export/a1/download');

    await expectLater(_server(409, {'message': 'x', 'error_code': 'EXPORT_IN_PROGRESS'}).repo.requestExport(),
        throwsA(isA<DataExportRefused>().having((e) => e.code, 'code', 'EXPORT_IN_PROGRESS')));
    await expectLater(_server(429, {'message': 'x', 'error_code': 'EXPORT_DAILY_LIMIT'}).repo.requestExport(),
        throwsA(isA<DataExportRefused>()));
    await expectLater(_server(404).repo.exports(), throwsA(isA<PrivacyUnsupported>()));
  });

  test('the profile reads leaderboard_hidden; absent stays null', () {
    expect(UserProfileModel.fromJson({'id': 1, 'leaderboard_hidden': true}).toEntity().leaderboardHidden, isTrue);
    expect(UserProfileModel.fromJson({'id': 1}).toEntity().leaderboardHidden, isNull);
  });
}
