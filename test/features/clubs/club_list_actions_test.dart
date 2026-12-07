import 'package:finnet/features/clubs/data/club_list_actions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../events/events_fakes.dart';

void main() {
  late RouteAdapter api;
  const actions = ClubListActions();

  setUp(() => api = useFakeApi());

  test("follow and unfollow return the server's answer, or null", () async {
    api
      ..on('POST', '/clubs/follow/5', {'is_following': true})
      ..on('POST', '/clubs/unfollow/5', {'message': 'ok'});
    expect(await actions.setFollowing(5, follow: true), isTrue);
    expect(await actions.setFollowing(5, follow: false), isNull);
    expect(api.sent('POST', '/clubs/follow/5'), hasLength(1));
    expect(api.sent('POST', '/clubs/unfollow/5'), hasLength(1));
  });

  test('hide and pin post to their own addresses', () async {
    api
      ..on('POST', '/clubs/hide/5', {})
      ..on('POST', '/clubs/pin/5', {});
    await actions.toggleHidden(5);
    await actions.togglePinned(5);
    expect(api.sent('POST', '/clubs/hide/5'), hasLength(1));
    expect(api.sent('POST', '/clubs/pin/5'), hasLength(1));
  });
}
