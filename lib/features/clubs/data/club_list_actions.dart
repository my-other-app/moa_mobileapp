import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/clubs/data/club_follow_service.dart'
    show trackingQuery;

/// What a person does to a club from a list: follow from a card, hide its
/// events, pin it. The screens call this, not the API.
class ClubListActions {
  const ClubListActions();

  /// Follow (or unfollow) [clubId]. Returns whether the server says they
  /// follow it now, or null when its answer does not say. A follow is
  /// credited to the club's tracking link, if one opened the app.
  Future<bool?> setFollowing(int clubId, {required bool follow}) async {
    final res = await APIService.instance.request(
      follow ? '/clubs/follow/$clubId' : '/clubs/unfollow/$clubId',
      DioMethod.post,
      query: follow ? trackingQuery() : null,
    );
    return jsonBool(jsonObject(res.data)?['is_following']);
  }

  /// Unfollow [clubId].
  Future<void> unfollow(int clubId) =>
      APIService.instance.request('/clubs/unfollow/$clubId', DioMethod.post);

  /// Hide (or show again) [clubId]'s events: the server flips it.
  Future<void> toggleHidden(int clubId) =>
      APIService.instance.request('/clubs/hide/$clubId', DioMethod.post);

  /// Pin (or unpin) [clubId]: the server flips it.
  Future<void> togglePinned(int clubId) =>
      APIService.instance.request('/clubs/pin/$clubId', DioMethod.post);
}

final clubListActionsProvider =
    Provider<ClubListActions>((ref) => const ClubListActions());
