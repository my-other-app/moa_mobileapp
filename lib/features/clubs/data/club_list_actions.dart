import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/clubs/domain/club_summary.dart';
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

/// The first [followedClubsLimit] clubs the person follows
/// (`/clubs/list?is_following=true`), for Following's "Your clubs" strip;
/// the whole list is the Community tab's. Empty when signed out.
const followedClubsLimit = 20;

final followedClubsProvider = FutureProvider<List<ClubSummary>>((ref) async {
  if (!ref.watch(isAuthenticatedProvider)) return const [];
  final res = await APIService.instance.request(
    '/clubs/list?is_following=true&offset=0&limit=$followedClubsLimit',
    DioMethod.get,
    cache: CachePolicy.shared,
  );
  final data = res.data;
  return ClubSummary.listFrom(data is Map ? data['items'] : null);
});

final clubListActionsProvider =
    Provider<ClubListActions>((ref) => const ClubListActions());

/// The clubs at a college ([orgId]: the person's organization), for the
/// clubs directory's "AT CET · 9 CLUBS" group and its "Your college" chip
/// (`/clubs/list?org_id=`, which also says whether they follow each).
/// Empty when signed out.
const collegeClubsLimit = 50;

final collegeClubsProvider =
    FutureProvider.autoDispose.family<List<ClubSummary>, int>((ref, orgId) async {
  if (!ref.watch(isAuthenticatedProvider) || orgId <= 0) return const [];
  final res = await APIService.instance.request(
    '/clubs/list?org_id=$orgId&offset=0&limit=$collegeClubsLimit',
    DioMethod.get,
    cache: CachePolicy.shared,
  );
  final data = res.data;
  return ClubSummary.listFrom(data is Map ? data['items'] : null);
});
