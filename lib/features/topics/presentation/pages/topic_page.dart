import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:finnet/core/config/app_config.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_empty.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/redesign/discover_event_row.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_sections.dart';
import 'package:finnet/features/home/presentation/redesign/discover_feed_page.dart' show clubTopicsLine;
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/topics/domain/entities/topic.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:finnet/features/topics/presentation/redesign/topic_view.dart';
import 'package:finnet/features/topics/presentation/widgets/topic_style.dart';
import 'package:finnet/shared/utils/image_url.dart';
import 'package:finnet/shared/utils/share_origin.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/widgets/shimmer_widgets.dart';

/// Clubs shown on a topic's page; the rest are in the clubs directory.
const topicPageClubs = 8;

/// Events shown on a topic's page (Figma X7: three); "See all N" opens
/// Find events with the topic.
const topicPageEvents = 3;

/// A topic's page (Figma X7) -- the website's `/topics/{slug}`: its hero,
/// name, what it covers and its numbers, FOLLOW TOPIC (adds its interests
/// to the person's), its next events, its clubs and the other topics. A
/// link's `?interest=` narrows the events and clubs to that interest.
class TopicPage extends ConsumerStatefulWidget {
  const TopicPage({super.key, required this.slug, this.interest});

  final String slug;

  /// One of the topic's interests to start narrowed to.
  final int? interest;

  @override
  ConsumerState<TopicPage> createState() => _TopicPageState();
}

class _TopicPageState extends ConsumerState<TopicPage> {
  late int? _interest = widget.interest;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/explore');
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(topicPageProvider(widget.slug));
    final topic = async.valueOrNull;

    if (topic != null) {
      // Only one of its own interests narrows it.
      final interest =
          topic.interests.where((i) => i.id == _interest).firstOrNull;
      return Scaffold(
        backgroundColor: context.moa.bg,
        body: SafeArea(
          bottom: false,
          child: _TopicBody(
            topic: topic,
            interestId: interest?.id,
            interestName: interest?.name,
            onInterest: (id) => setState(() => _interest = id),
            onBack: _back,
          ),
        ),
      );
    }

    final Widget body;
    if (async.isLoading) {
      body = const ShimmerList(
        itemCount: 4,
        padding: EdgeInsets.all(16),
        itemBuilder: _skeletonRow,
      );
    } else if (async.hasError) {
      body = ErrorView(
        message: "Couldn't load this topic.",
        onRetry: () => ref.invalidate(topicPageProvider(widget.slug)),
      );
    } else {
      body = ListView(children: [
        MoaEmptyState(
          key: const ValueKey('topic-missing'),
          title: "We couldn't find that topic",
          body: 'The link may be old, or the topic may have a new name.',
          actionLabel: 'Find events',
          onAction: () => context.push(findEventsPath),
          linkLabel: 'Browse clubs',
          onLink: () => context.push(clubsDirectoryPath),
        ),
      ]);
    }

    return Scaffold(
      backgroundColor: context.moa.bg,
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: MoaSquareIconButton(icon: MoaIcons.arrowLeft, onTap: _back, semanticLabel: 'Back'),
            ),
          ),
          Expanded(child: body),
        ]),
      ),
    );
  }
}

Widget _skeletonRow(BuildContext context, int index) =>
    const ShimmerBox(height: 92);

class _TopicBody extends ConsumerWidget {
  const _TopicBody({
    required this.topic,
    required this.interestId,
    required this.interestName,
    required this.onInterest,
    required this.onBack,
  });

  final Topic topic;
  final int? interestId;
  final String? interestName;
  final ValueChanged<int?> onInterest;
  final VoidCallback onBack;

  Future<void> _share(BuildContext context) async {
    final url = '${AppConfig.publicSiteUrl}${topicLocation(topic.slug)}';
    try {
      await Share.share('${topic.label} on MyOtherApp: $url',
          subject: topic.label, sharePositionOrigin: shareOriginOf(context));
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text("Couldn't open sharing. Try again.")));
    }
  }

  Future<void> _follow(BuildContext context, WidgetRef ref, bool following) async {
    if (!ref.read(isAuthenticatedProvider)) {
      startSignIn(context, ref);
      return;
    }
    final mine = {
      for (final i in ref.read(profileProvider).profile?.interests ?? const []) i.id as int
    };
    final its = {for (final i in topic.interests) i.id};
    final next = following ? mine.difference(its) : mine.union(its);
    final ok = await ref.read(profileProvider.notifier).updateInterests(next.toList());
    if (!ok && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          content: Text(following
              ? 'Could not unfollow the topic. Try again.'
              : 'Could not follow the topic. Try again.')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventFilters = EventFilters(topic: topic.slug, interest: interestId);
    final clubFilters = ClubFilters(topic: topic.slug, interest: interestId);
    final events = ref.watch(eventSearchProvider(eventFilters));
    final eventsNotifier = ref.read(eventSearchProvider(eventFilters).notifier);
    final clubs = ref.watch(clubSearchProvider(clubFilters));
    final others = (ref.watch(topicDirectoryProvider).valueOrNull ?? const [])
        .where((t) => t.slug != topic.slug)
        .toList();
    final palette = TopicPalette.of(context, topic);
    final signedIn = ref.watch(isAuthenticatedProvider);
    final profile = signedIn ? ref.watch(profileProvider).profile : null;
    final mine = <int>{
      for (final i in profile?.interests ?? const []) i.id as int,
    };
    // The profile's interests decide; until it has loaded, the server's
    // word (D4 `following`).
    final following = signedIn && profile == null && topic.following != null
        ? topic.following!
        : topic.interests.isNotEmpty && topic.interests.every((i) => mine.contains(i.id));
    final art = topic.iconType == 'image' ? imageUrlFrom(topic.icon) : null;

    // The topic's own numbers describe the whole topic: not shown narrowed.
    final upcoming = interestId == null ? topic.upcomingEvents : null;
    final clubCount = interestId == null ? topic.clubs : null;
    final eventTotal = upcoming ?? (events.items.isEmpty ? null : events.total);
    final clubTotal = clubCount ?? (clubs.items.isEmpty ? null : clubs.total);

    Widget eventsBlock() {
      if (events.isLoading && events.items.isEmpty) {
        return const ListSkeleton(rows: 3);
      }
      if (events.error != null && events.items.isEmpty) {
        return ErrorView(
            compact: true, message: events.error, onRetry: eventsNotifier.load);
      }
      if (events.items.isEmpty) {
        final what = interestName ?? topic.label;
        return MoaEmptyState(
          key: const ValueKey('topic-events-empty'),
          title: 'No upcoming $what events right now',
          body: "Clubs add new events all the time. Follow a club below to "
              "hear first, or see everything that's on.",
          actionLabel: 'Browse all events',
          onAction: () => context.push(findEventsPath),
          linkLabel: interestId == null ? null : 'All of ${topic.label}',
          onLink: interestId == null ? null : () => onInterest(null),
        );
      }
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
        child: Column(
          key: const ValueKey('topic-events'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: moaRowsWithDividers(context, [
            for (final e in events.items.take(topicPageEvents))
              DiscoverEventRow(key: ValueKey('topic-event-${e.id}'), event: e),
          ]),
        ),
      );
    }

    return AppRefresh(
      onRefresh: () async {
        ref.invalidate(topicPageProvider(topic.slug));
        await eventsNotifier.refresh();
      },
      child: ListView(
        key: const ValueKey('topic-page'),
        padding: EdgeInsets.only(bottom: MoaSpace.s16 + MediaQuery.paddingOf(context).bottom),
        children: [
          Builder(
            builder: (shareContext) => TopicHero(
              tint: palette.tint,
              art: art == null ? null : NetworkImage(art),
              onBack: onBack,
              onShare: () => _share(shareContext),
            ),
          ),
          const SizedBox(height: MoaSpace.s20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
            child: TopicTitleBlock(
              name: interestName ?? topic.label,
              description: interestName == null ? topic.description : 'In ${topic.label}',
              stats: [
                if (upcoming != null) (value: formatCount(upcoming), label: 'upcoming'),
                if (clubCount != null) (value: formatCount(clubCount), label: clubCount == 1 ? 'club' : 'clubs'),
                if (interestId == null && topic.followers != null)
                  (value: formatCount(topic.followers!), label: 'following'),
              ],
              following: following,
              onFollow: topic.interests.isEmpty ? null : () => _follow(context, ref, following),
              below: interestName == null
                  ? null
                  : Align(
                      alignment: Alignment.centerLeft,
                      child: MoaChip(
                        key: ValueKey('topic-interest-$interestId'),
                        label: interestName!,
                        selected: true,
                        onTap: () => onInterest(null),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: MoaSpace.s24),
          MoaSectionHead(
            title: 'Upcoming',
            seeAllLabel: eventTotal == null ? 'See all' : 'See all ${formatCount(eventTotal)}',
            onSeeAll: events.items.isEmpty
                ? null
                : () => context.push(findEventsLocation(eventFilters)),
          ),
          const SizedBox(height: MoaSpace.s16),
          eventsBlock(),
          if (clubs.items.isNotEmpty) ...[
            const SizedBox(height: MoaSpace.s24),
            MoaSectionHead(
              title: 'Clubs in ${interestName ?? topic.label}',
              seeAllLabel: clubTotal == null ? 'See all' : 'See all ${formatCount(clubTotal)}',
              onSeeAll: () => context.push(clubsDirectoryLocation(clubFilters)),
            ),
            const SizedBox(height: MoaSpace.s12),
            MoaRail(
              key: const ValueKey('topic-clubs'),
              height: 196,
              gap: MoaSpace.s12,
              children: [
                for (final club in clubs.items.take(topicPageClubs))
                  MoaPopularClubCard(
                    key: ValueKey('topic-club-${club.id}'),
                    name: club.name,
                    logo: imageUrlFrom(club.logo) == null ? null : NetworkImage(imageUrlFrom(club.logo)!),
                    place: club.locationName,
                    topics: clubTopicsLine(club),
                    stats: '${plural(club.followers, 'follower')} · ${club.upcomingEvents} upcoming',
                    onTap: () => openDiscoverClub(context, id: club.id, slug: club.slug, name: club.name),
                  ),
              ],
            ),
          ],
          if (others.isNotEmpty) ...[
            const SizedBox(height: MoaSpace.s24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
              child: TopicRelated(topics: [
                for (final t in others)
                  (
                    key: 'topic-chip-${t.slug}',
                    name: t.label,
                    onTap: () => context.push(topicLocation(t.slug)),
                  ),
              ]),
            ),
          ],
        ],
      ),
    );
  }
}
