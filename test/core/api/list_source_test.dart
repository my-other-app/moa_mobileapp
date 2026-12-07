import 'package:finnet/core/api/list_source.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../features/events/events_fakes.dart';

void main() {
  test('get answers the body, with the query sent', () async {
    final api = useFakeApi()
      ..on('GET', '/clubs/list', {
        'items': [
          {'id': 1}
        ]
      });
    final body = await const ListSource()
        .get('/clubs/list', query: {'search': 'robo', 'limit': 20});
    expect(body, {
      'items': [
        {'id': 1}
      ]
    });
    final sent = api.sent('GET', '/clubs/list').single;
    expect(sent.queryParameters['search'], 'robo');
  });
}
