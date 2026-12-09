import 'package:dio/dio.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/home/presentation/redesign/following_feed_page.dart'
    show FollowingEvent, FollowingItem, FollowingPost;
import 'package:finnet/features/threads/data/models/thread_models.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A page of the merged Following feed; [next] is the keyset cursor.
class FollowingFeedChunk {
  const FollowingFeedChunk(this.items, this.next);
  final List<FollowingItem> items;
  final String? next;
}

/// The server has no `/threads/feed/following` (before batch 5 item 9).
class FollowingFeedUnsupported implements Exception {
  const FollowingFeedUnsupported();
}

/// `GET /threads/feed/following?after&limit` (backend batch 5 item 9):
/// posts and public events of the followed clubs, newest made first, one
/// cursor over both (owner Q7).
class FollowingFeedRepository {
  FollowingFeedRepository(this._dio);

  final Dio _dio;

  static const pageSize = 20;

  Future<FollowingFeedChunk> page({String? after, int limit = pageSize}) async {
    try {
      final res = await _dio.get<dynamic>('/threads/feed/following',
          queryParameters: {'limit': limit, if (after != null) 'after': after});
      final body = jsonObject(res.data);
      final items = <FollowingItem>[];
      for (final row in jsonObjects(body?['items'])) {
        final kind = jsonString(row['kind']);
        if (kind == 'event') {
          final event = jsonObject(row['event']);
          if (event != null && event['id'] != null) items.add(FollowingEvent(event));
        } else if (kind == 'post') {
          final post = jsonObject(row['post']);
          if (post == null) continue;
          try {
            items.add(FollowingPost(ThreadModel.fromJson(post).toEntity()));
          } catch (e) {
            debugPrint('Following feed: skipped a post: $e');
          }
        }
      }
      return FollowingFeedChunk(items, jsonString(body?['next_cursor']));
    } catch (e) {
      final s = statusCodeOf(e);
      if (s == 405 || (s == 404 && errorCodeOf(e) == null)) throw const FollowingFeedUnsupported();
      rethrow;
    }
  }
}

final followingFeedRepositoryProvider =
    Provider<FollowingFeedRepository>((ref) => FollowingFeedRepository(ref.watch(dioProvider)));

/// The merged feed as the page shows it.
class FollowingFeedState {
  const FollowingFeedState({
    this.items = const [],
    this.next,
    this.loading = true,
    this.loadingMore = false,
    this.unsupported = false,
    this.error,
  });

  final List<FollowingItem> items;
  final String? next;
  final bool loading;
  final bool loadingMore;

  /// An older server: the page falls back to merging /events/list and
  /// /threads/feed itself.
  final bool unsupported;
  final String? error;

  bool get hasMore => next != null;
}

class FollowingFeedNotifier extends StateNotifier<FollowingFeedState> {
  FollowingFeedNotifier(this._repo) : super(const FollowingFeedState()) {
    refresh();
  }

  final FollowingFeedRepository _repo;

  Future<void> refresh() async {
    try {
      final p = await _repo.page();
      if (mounted) state = FollowingFeedState(items: p.items, next: p.next, loading: false);
    } on FollowingFeedUnsupported {
      if (mounted) state = const FollowingFeedState(loading: false, unsupported: true);
    } catch (e) {
      if (mounted) {
        state = FollowingFeedState(
            items: state.items, next: state.next, loading: false, error: 'Could not load your Following feed.');
      }
    }
  }

  Future<void> loadMore() async {
    final s = state;
    if (s.next == null || s.loadingMore || s.loading) return;
    state = FollowingFeedState(items: s.items, next: s.next, loading: false, loadingMore: true);
    try {
      final p = await _repo.page(after: s.next);
      if (mounted) state = FollowingFeedState(items: [...s.items, ...p.items], next: p.next, loading: false);
    } catch (_) {
      if (mounted) state = FollowingFeedState(items: s.items, next: s.next, loading: false);
    }
  }
}

final followingFeedProvider = StateNotifierProvider.autoDispose<FollowingFeedNotifier, FollowingFeedState>(
    (ref) => FollowingFeedNotifier(ref.watch(followingFeedRepositoryProvider)));
