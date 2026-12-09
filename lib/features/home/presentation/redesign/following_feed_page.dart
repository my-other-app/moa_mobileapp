import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_following.dart';
import 'package:finnet/core/utils/time_ago.dart';
import 'package:finnet/features/clubs/data/club_list_actions.dart';
import 'package:finnet/features/clubs/domain/club_summary.dart';
import 'package:finnet/features/discover/domain/entities/discover_club.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/events/presentation/utils/event_feed.dart';
import 'package:finnet/features/events/presentation/utils/saved_feed.dart';
import 'package:finnet/features/home/data/following_feed_repository.dart';
import 'package:finnet/features/home/presentation/redesign/home_following_view.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/threads/domain/entities/thread.dart';
import 'package:finnet/features/threads/presentation/providers/threads_provider.dart';
import 'package:finnet/shared/utils/image_url.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Home › Following, redesigned (Figma H2/H3): the followed clubs as a strip,
/// then their events (`/events/list?is_following`, a page at a time) and
/// their posts (`/following/posts`, by cursor) in one feed. No clubs yet:
/// clubs to follow from Discover's list.
class FollowingFeedPage extends ConsumerStatefulWidget {
  const FollowingFeedPage({super.key});

  @override
  ConsumerState<FollowingFeedPage> createState() => _FollowingFeedPageState();
}

class _FollowingFeedPageState extends ConsumerState<FollowingFeedPage>
    with AutomaticKeepAliveClientMixin, SavedFirstPageFeed<FollowingFeedPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  String feedPage(int offset) =>
      '/events/list?is_following=true&is_ended=false&offset=$offset&limit=${SavedFirstPageFeed.pageSize}';

  @override
  CachePolicy get feedPolicy => CachePolicy.shared;

  @override
  String get feedErrorFallback => 'Could not load events from clubs you follow.';

  /// Clubs followed from the empty state's suggestions, this visit (the
  /// feed takes them in at the next pull to refresh).
  final _followed = <int>{};

  /// The server's merged feed (batch 5 item 9) first; an older server
  /// without it falls back to merging /events/list and /threads/feed here.
  bool _fallback = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual<bool>(followingFeedProvider.select((s) => s.unsupported), (_, unsupported) {
      if (unsupported && !_fallback) {
        setState(() => _fallback = true);
        fetchFirstPage();
      }
    }, fireImmediately: true);
  }

  Future<void> _refresh() async {
    ref.invalidate(followedClubsProvider);
    if (!_fallback) return ref.read(followingFeedProvider.notifier).refresh();
    await Future.wait([fetchFirstPage(), ref.read(followingThreadsProvider.notifier).refresh()]);
  }

  bool _onScroll(ScrollNotification n) {
    if (!_fallback) {
      if (n is ScrollEndNotification && n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
        ref.read(followingFeedProvider.notifier).loadMore();
      }
      return false;
    }
    onFeedScroll(n);
    if (n is ScrollEndNotification && n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
      final posts = ref.read(followingThreadsProvider);
      if (posts.hasMore && !posts.isLoadingMore && !posts.isLoading) {
        ref.read(followingThreadsProvider.notifier).loadMore();
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final clubs = ref.watch(followedClubsProvider);
    final merged = ref.watch(followingFeedProvider);
    if (!_fallback) {
      if (merged.loading || (clubs.isLoading && !clubs.hasValue)) {
        return const Center(key: ValueKey('following-loading'), child: AppSpinner());
      }
      if (merged.error != null && merged.items.isEmpty) {
        return ErrorView(message: merged.error, onRetry: _refresh);
      }
      final followed = clubs.valueOrNull ?? const [];
      if (followed.isEmpty && merged.items.isEmpty) return _empty(context);
      return _feed(context, followed, merged.items, more: merged.hasMore);
    }
    final posts = ref.watch(followingThreadsProvider);
    if (isLoading || (clubs.isLoading && !clubs.hasValue)) {
      return const Center(key: ValueKey('following-loading'), child: AppSpinner());
    }
    if (errorMessage != null && events.isEmpty) {
      return ErrorView(message: errorMessage, onRetry: _refresh);
    }

    final followed = clubs.valueOrNull ?? const [];
    if (followed.isEmpty && events.isEmpty && posts.threads.isEmpty) return _empty(context);

    final items = followingFeedItems(
      events: [for (final e in events) if (e is Map) Map<String, dynamic>.from(e)],
      posts: posts.threads,
      eventsComplete: !hasMore,
      postsComplete: !posts.hasMore,
    );
    return _feed(context, followed, items, more: hasMore || posts.hasMore);
  }

  Widget _feed(BuildContext context, List<ClubSummary> followed, List<FollowingItem> items, {required bool more}) {
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: HomeFollowingFeed(
          physics: const AlwaysScrollableScrollPhysics(),
          clubs: [
            for (final c in followed)
              MoaClubBubble(
                key: ValueKey('following-club-${c.id}'),
                name: c.name,
                logo: c.logoUrl == null ? null : NetworkImage(c.logoUrl!),
                ring: c.logoUrl != null,
                onTap: () => openDiscoverClub(context, id: c.id, slug: c.slug, name: c.name),
              ),
          ],
          items: [
            for (final item in items)
              switch (item) {
                FollowingEvent(:final event) => _event(context, event),
                FollowingPost(:final post) => _post(context, post),
              },
          ],
          footer: more ? const Center(child: AppSpinner()) : null,
        ),
      ),
    );
  }

  Widget _event(BuildContext context, Map<String, dynamic> event) {
    final club = event['club'] is Map ? Map<String, dynamic>.from(event['club'] as Map) : const <String, dynamic>{};
    final id = event['id'];
    final logo = imageUrlFrom(club['logo']);
    final poster = imageUrlFrom(event['poster']);
    void open() => context.push('/events/$id');
    return MoaEventPost(
      key: ValueKey('following-event-$id'),
      title: '${event['name'] ?? ''}',
      club: '${club['name'] ?? ''}',
      meta: eventCardTags(event).join('  ✷  '),
      logo: logo == null ? null : NetworkImage(logo),
      poster: poster == null ? null : NetworkImage(poster),
      onOpen: id == null ? null : open,
    );
  }

  Widget _post(BuildContext context, Thread t) {
    final (title, body) = postHeadline(t);
    final logo = t.club.logoUrl;
    return MoaClubPostCard(
      key: ValueKey('following-post-${t.id}'),
      title: title,
      byline: '${t.club.name} · ${timeAgo(t.createdAt)}',
      body: body,
      logo: logo == null ? null : NetworkImage(logo),
      onOpen: () => openDiscoverThread(context, t.id),
    );
  }

  Widget _empty(BuildContext context) {
    final home = ref.watch(discoverHomeProvider).valueOrNull;
    final college = ref.watch(profileProvider).profile?.organization?.name;
    final suggestions = <DiscoverClub>[
      if (home != null) ...{for (final c in [...home.nearClubs, ...home.popularClubs]) c.id: c}.values,
    ].take(3).toList();
    return RefreshIndicator(
      onRefresh: _refresh,
      child: HomeFollowingEmpty(
        physics: const AlwaysScrollableScrollPhysics(),
        onViewClubs: () => context.push(clubsDirectoryLocation()),
        suggestionsLabel: college == null || college.isEmpty ? 'Popular near you' : 'Popular at $college',
        suggestions: [
          for (final (i, c) in suggestions.indexed)
            MoaFollowRow(
              key: ValueKey('following-suggest-${c.id}'),
              name: c.name,
              subtitle: [
                if (c.interests.isNotEmpty) c.interests.take(2).join(', '),
                '${formatFollowers(c.followers)} followers',
              ].join(' · '),
              logo: imageUrlFrom(c.logo) == null ? null : NetworkImage(imageUrlFrom(c.logo)!),
              following: _followed.contains(c.id),
              divider: i < suggestions.length - 1,
              onOpen: () => openDiscoverClub(context, id: c.id, slug: c.slug, name: c.name),
              onFollow: () => _follow(c.id),
            ),
        ],
      ),
    );
  }

  Future<void> _follow(int id) async {
    final now = !_followed.contains(id);
    setState(() => now ? _followed.add(id) : _followed.remove(id));
    try {
      await ref.read(clubListActionsProvider).setFollowing(id, follow: now);
    } catch (_) {
      if (!mounted) return;
      setState(() => now ? _followed.remove(id) : _followed.add(id));
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(const SnackBar(content: Text('Could not follow the club. Try again.')));
    }
  }
}

/// "1,240".
String formatFollowers(int n) {
  final s = '$n';
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}

/// One row of the Following feed.
sealed class FollowingItem {
  const FollowingItem();
}

class FollowingEvent extends FollowingItem {
  const FollowingEvent(this.event);
  final Map<String, dynamic> event;
}

class FollowingPost extends FollowingItem {
  const FollowingPost(this.post);
  final Thread post;
}

/// Posts and events taken in turn (a post first), each in its own order:
/// events by date as the server sends them, posts newest first. The two
/// have no common clock, so they alternate. While one list has another
/// page to come and the loaded part runs out, the feed stops there (the
/// next page continues it) rather than running the other list on alone.
List<FollowingItem> followingFeedItems({
  required List<Map<String, dynamic>> events,
  required List<Thread> posts,
  required bool eventsComplete,
  required bool postsComplete,
}) {
  final out = <FollowingItem>[];
  var e = 0, p = 0;
  while (true) {
    final takePost = out.length.isEven || e >= events.length;
    if (takePost && p < posts.length) {
      out.add(FollowingPost(posts[p++]));
    } else if (e < events.length) {
      out.add(FollowingEvent(events[e++]));
    } else if (p < posts.length) {
      out.add(FollowingPost(posts[p++]));
    } else {
      break;
    }
    // One list ran out with more to come: wait for its next page.
    if ((p >= posts.length && !postsComplete && e < events.length) ||
        (e >= events.length && !eventsComplete && p < posts.length)) {
      break;
    }
  }
  return out;
}

/// A post's card title and text: its first line when it has more than one
/// (clubs write a headline), else "New post" / "Poll" over the whole text.
(String, String) postHeadline(Thread t) {
  final body = t.body.trim();
  final nl = body.indexOf('\n');
  if (nl > 0 && nl <= 60) return (body.substring(0, nl).trim(), body.substring(nl + 1).trim());
  return (t.kind == ThreadKind.poll ? 'Poll' : 'New post', body);
}
