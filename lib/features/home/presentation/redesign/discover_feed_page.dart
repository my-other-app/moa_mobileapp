import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_sign_in_nudge.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/core/error/failures.dart';
import 'package:finnet/features/discover/domain/entities/discover_club.dart';
import 'package:finnet/features/discover/domain/entities/discover_event.dart';
import 'package:finnet/features/discover/domain/entities/discover_results.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/discover/presentation/providers/discover_place_provider.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_sections.dart';
import 'package:finnet/features/discover/presentation/widgets/filter_widgets.dart';
import 'package:finnet/features/home/presentation/redesign/home_discover_view.dart';
import 'package:finnet/features/home/presentation/widgets/at_event_banner.dart';
import 'package:finnet/features/topics/domain/entities/topic.dart';
import 'package:finnet/features/topics/domain/topic_emoji.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:finnet/shared/utils/image_url.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Home › Discover, redesigned (Figma H0): the website's front page from
/// `/discover/home` (one request; its rails are a few each) and the topic
/// directory. "See all" opens Find events / the clubs directory, which page
/// server-side.
class DiscoverFeedPage extends ConsumerStatefulWidget {
  const DiscoverFeedPage({super.key});

  /// Event posts on the page before "See all N events".
  static const postsShown = 3;

  @override
  ConsumerState<DiscoverFeedPage> createState() => _DiscoverFeedPageState();
}

class _DiscoverFeedPageState extends ConsumerState<DiscoverFeedPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _refresh() async {
    ref.invalidate(discoverHomeProvider);
    try {
      await ref.read(discoverHomeProvider.future);
    } catch (_) {
      // The screen shows the failure.
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final home = ref.watch(discoverHomeProvider);
    // A page about the place before the one just picked is not drawn.
    final place = ref.watch(discoverPlaceProvider.select((s) => s.place?.point));
    final data = switch (home.valueOrNull) {
      final DiscoverHome h when place == null || h.where.point == place => h,
      _ => null,
    };
    if (data == null && !home.hasError) return const Center(key: ValueKey('discover-home-loading'), child: AppSpinner());
    if (data == null) {
      return ErrorView(
        key: const ValueKey('discover-home-error'),
        message: switch (home.error) { Failure f => f.message, _ => "Couldn't load what's on." },
        onRetry: () => ref.invalidate(discoverHomeProvider),
      );
    }

    final topics = ref.watch(topicDirectoryProvider).valueOrNull ?? const <Topic>[];
    final where = data.where;
    final events = discoverPosts(data);
    final total = data.stats.upcomingEvents;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: HomeDiscoverFeed(
        key: const ValueKey('discover-home'),
        physics: const AlwaysScrollableScrollPhysics(),
        // Signed out (Figma H5): the sign-in nudge where the at-the-event
        // banner would be.
        top: ref.watch(isAuthenticatedProvider)
            ? const AtEventBanner()
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: MoaSignInNudge(
                    key: const ValueKey('home-sign-in-nudge'),
                    onTap: () => startSignIn(context, ref)),
              ),
        place: where.isPlaced ? nearLabel(where) : 'Everywhere',
        onPlace: () => _pickPlace(where),
        counts: discoverCounts(data),
        quickFilters: _quickFilters(where),
        events: [
          for (final e in events.take(DiscoverFeedPage.postsShown))
            MoaEventPost(
              key: ValueKey('discover-event-${e.id}'),
              title: e.name,
              club: e.club?.name ?? '',
              meta: discoverPostMeta(e).join('  ✷  '),
              logo: _image(e.club?.logo),
              poster: _image(e.poster),
              onOpen: () => openDiscoverEvent(context, e.id),
            ),
        ],
        empty: DiscoverEmpty(
          key: const ValueKey('discover-home-empty'),
          title: "It's quiet out here",
          message: 'No events to show yet. Clubs add new events all the time — look further afield.',
          actionLabel: 'Browse all events',
          onAction: () => context.push(findEventsLocation(EventFilters.none)),
        ),
        seeAllEventsLabel: total > 0 ? 'See all $total events' : (events.isEmpty ? null : 'See all events'),
        onSeeAllEvents: () => context.push(findEventsLocation(where.isPlaced
            ? const EventFilters(place: DiscoverPlace.near, sort: EventSort.distance)
            : EventFilters.none)),
        topics: [
          for (final t in topics)
            MoaTopicTile(
              key: ValueKey('browse-topic-${t.slug}'),
              title: t.label,
              subtitle: (t.upcomingEvents ?? 0) > 0 ? plural(t.upcomingEvents!, 'upcoming event') : null,
              art: _image(t.iconType == 'image' ? t.icon : null),
              onTap: () => context.push(topicLocation(t.slug)),
            ),
        ],
        onSeeAllTopics: () => context.push(topicsPath),
        clubs: [
          for (final club in _clubs(data))
            MoaPopularClubCard(
              key: ValueKey('discover-club-club-${club.id}'),
              name: club.name,
              logo: _image(club.logo),
              place: club.locationName,
              topics: clubTopicsLine(club),
              stats: '${plural(club.followers, 'follower')} · ${club.upcomingEvents} upcoming',
              onTap: () => openDiscoverClub(context, id: club.id, slug: club.slug, name: club.name),
            ),
        ],
        onSeeAllClubs: () => context.push(clubsDirectoryLocation()),
      ),
    );
  }

  Future<void> _pickPlace(DiscoverWhere where) async {
    final college = ref.read(isAuthenticatedProvider) ? ref.read(profileProvider).profile?.organization : null;
    final picked = await showWhereSheet(context,
        where: where,
        place: where.isPlaced ? DiscoverPlace.near : DiscoverPlace.everywhere,
        college: college,
        offerOnline: true);
    if (picked == null || !mounted) return;
    final places = ref.read(discoverPlaceProvider.notifier);
    switch (picked) {
      case PlacePick(:final place):
        context.push(findEventsLocation(place == DiscoverPlace.near
            ? const EventFilters(place: DiscoverPlace.near, sort: EventSort.distance)
            : EventFilters.none));
      case CityPick(:final city):
        places.pick(city);
      case CurrentLocationPick():
        await useMyLocation(ref);
      case OnlinePick():
        context.push(findEventsLocation(const EventFilters(format: EventFormat.online)));
    }
  }

  List<Widget> _quickFilters(DiscoverWhere where) {
    MoaQuickFilterChip chip(String id, String label, MoaIcons icon, MoaTopicTone tone, String location) =>
        MoaQuickFilterChip(
            key: ValueKey('discover-quick-$id'),
            label: label,
            icon: icon,
            tone: tone,
            onTap: () => context.push(location));
    return [
      chip('today', 'Today', MoaIcons.calendar, MoaTopicTone.red,
          findEventsLocation(const EventFilters(when: EventWhen.today))),
      chip('weekend', 'This weekend', MoaIcons.sofa, MoaTopicTone.purple,
          findEventsLocation(const EventFilters(when: EventWhen.thisWeekend))),
      chip('free', 'Free', MoaIcons.ticket, MoaTopicTone.teal,
          findEventsLocation(const EventFilters(price: EventPrice.free))),
      chip('online', 'Online', MoaIcons.video, MoaTopicTone.blue,
          findEventsLocation(const EventFilters(format: EventFormat.online))),
      if (where.isPlaced)
        chip('near', 'Near me', MoaIcons.navigation, MoaTopicTone.pink,
            findEventsLocation(const EventFilters(place: DiscoverPlace.near, sort: EventSort.distance))),
      chip('calendar', 'Calendar', MoaIcons.calendar, MoaTopicTone.teal,
          findEventsLocation(EventFilters.none, calendar: true)),
    ];
  }

  /// Clubs near first, then further, then the most followed; each once.
  static List<DiscoverClub> _clubs(DiscoverHome h) {
    final seen = <int>{};
    return [
      for (final c in [...h.nearClubs, ...h.moreClubs, ...h.popularClubs])
        if (seen.add(c.id)) c,
    ];
  }

  static ImageProvider? _image(Object? raw) {
    final url = imageUrlFrom(raw);
    return url == null ? null : NetworkImage(url);
  }
}

/// The events Discover shows as posts: near, else this week, else popular.
List<DiscoverEvent> discoverPosts(DiscoverHome h) =>
    h.nearEvents.isNotEmpty ? h.nearEvents : (h.thisWeek.isNotEmpty ? h.thisWeek : h.popular);

/// "18 events · 6 clubs near you" (Figma H0's line under WHAT'S ON).
String discoverCounts(DiscoverHome h) {
  final s = h.stats;
  final parts = [
    if (s.upcomingEvents > 0) plural(s.upcomingEvents, 'event'),
    if (s.clubs > 0) plural(s.clubs, 'club'),
  ];
  if (parts.isEmpty) return 'Events, clubs and what they are up to';
  return '${parts.join(' · ')}${h.where.isPlaced ? ' near you' : ''}';
}

/// "Hackathon ✷ In person ✷ ₹499 ✷ 2 days" as its parts.
List<String> discoverPostMeta(DiscoverEvent e, {TargetPlatform? platform}) {
  final category = e.category?.name.trim() ?? '';
  final price = cardPrice(e, platform: platform);
  int? days;
  if (e.startsAt != null && e.endsAt != null) {
    final a = e.startsAt!.toLocal(), b = e.endsAt!.toLocal();
    days = DateTime(b.year, b.month, b.day).difference(DateTime(a.year, a.month, a.day)).inDays + 1;
  }
  return [
    if (category.isNotEmpty) category,
    e.isOnline ? 'Online' : 'In person',
    if (price != null) price,
    if (days != null && days > 0) plural(days, 'day'),
  ];
}

/// "🚀 Startups · 💡 Innovation": the club's first two topics.
String? clubTopicsLine(DiscoverClub club) {
  final parts = [
    for (final t in club.topics.take(2)) [if (t.emoji != null) t.emoji!, t.label].join(' '),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
