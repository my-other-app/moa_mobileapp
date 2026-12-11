import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_empty.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/clubs/data/club_list_actions.dart';
import 'package:finnet/features/clubs/domain/club_summary.dart';
import 'package:finnet/features/discover/domain/entities/discover_club.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/discover/presentation/providers/discover_place_provider.dart';
import 'package:finnet/features/discover/presentation/providers/discover_providers.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_sections.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/topics/presentation/providers/topics_provider.dart';
import 'package:finnet/shared/utils/image_url.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/widgets/fade_switch.dart';

/// One club as the directory draws it (Figma X8): from the search
/// (`/discover/clubs`) or from the college's list (`/clubs/list?org_id=`).
typedef DirectoryClub = ({
  int id,
  String name,
  String? slug,
  String? logo,
  String meta,

  /// The card's own `is_following` when the server sends it (owner, 11
  /// Dec: prefer it); null otherwise.
  bool? following,
});

/// "Startups · 212 followers": the club's first interest (else topic),
/// then its followers.
String clubMetaLine(String? kind, int followers) => [
      if (kind != null && kind.trim().isNotEmpty) kind.trim(),
      plural(followers, 'follower'),
    ].join(' · ');

DirectoryClub directoryClubOf(DiscoverClub c) => (
      id: c.id,
      name: c.name,
      slug: c.slug,
      logo: imageUrlFrom(c.logo),
      meta: clubMetaLine(
          c.interests.firstOrNull ?? c.topics.firstOrNull?.name, c.followers),
      following: c.isFollowing,
    );

DirectoryClub directoryClubOfSummary(ClubSummary c) => (
      id: c.id,
      name: c.name,
      slug: c.slug.isEmpty ? null : c.slug,
      logo: c.logoUrl,
      meta: clubMetaLine(c.interests.firstOrNull, c.followersCount),
      following: c.isFollowing,
    );

/// "CET" from "College of Engineering Trivandrum (CET)"; else the name.
String collegeShortName(String name) {
  final m = RegExp(r'\(([^)]+)\)\s*$').firstMatch(name.trim());
  return m?.group(1)?.trim() ?? name.trim();
}

/// Find clubs (Figma X8 "Clubs"): search by name, All / Your college / a
/// topic, then the clubs at the person's college ("AT CET · 9 CLUBS") and
/// those around their place ("AROUND TRIVANDRUM"), each with Follow. The
/// website's `/clubs`; `?interest=` and `?sort=` links still narrow it.
class ClubsDirectoryPage extends ConsumerStatefulWidget {
  const ClubsDirectoryPage({super.key, this.initialFilters = ClubFilters.none});

  factory ClubsDirectoryPage.fromParams(Map<String, String> params,
          {Key? key}) =>
      ClubsDirectoryPage(
          key: key, initialFilters: ClubFilters.fromParams(params));

  final ClubFilters initialFilters;

  @override
  ConsumerState<ClubsDirectoryPage> createState() => _ClubsDirectoryPageState();
}

class _ClubsDirectoryPageState extends ConsumerState<ClubsDirectoryPage> {
  late ClubFilters _filters = widget.initialFilters.normalized();
  late final TextEditingController _search =
      TextEditingController(text: _filters.q);

  /// "Your college" picked: the college's clubs alone.
  bool _college = false;

  /// Follows changed here, by club id, over what the server said.
  final _followed = <int, bool>{};

  /// The directory's whole size, once seen unfiltered ("Search 42 clubs").
  int? _all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _apply(ClubFilters next) {
    final normalized = next.normalized();
    if (normalized == _filters) return;
    setState(() => _filters = normalized);
    if (_search.text != normalized.q) _search.text = normalized.q;
  }

  Future<void> _follow(int id, bool now) async {
    if (!ref.read(isAuthenticatedProvider)) {
      startSignIn(context, ref);
      return;
    }
    final next = !now;
    setState(() => _followed[id] = next);
    try {
      await ref.read(clubListActionsProvider).setFollowing(id, follow: next);
      ref.invalidate(followedClubsProvider);
    } catch (_) {
      if (!mounted) return;
      setState(() => _followed[id] = now);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
          content: Text(next
              ? 'Could not follow the club. Try again.'
              : 'Could not unfollow the club. Try again.')));
    }
  }

  Widget _row(DirectoryClub club, Set<int> followed) {
    final following = _followed[club.id] ?? club.following ?? followed.contains(club.id);
    return MoaClubRow(
      key: ValueKey('discover-club-club-${club.id}'),
      followKey: ValueKey('discover-club-follow-${club.id}'),
      name: club.name,
      meta: club.meta,
      logo: club.logo == null ? null : NetworkImage(club.logo!),
      following: following,
      onOpen: () => openDiscoverClub(context,
          id: club.id, slug: club.slug, name: club.name),
      onFollow: () => _follow(club.id, following),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(clubSearchProvider(_filters));
    final notifier = ref.read(clubSearchProvider(_filters).notifier);
    final topics = ref.watch(topicDirectoryProvider).valueOrNull ?? const [];
    final signedIn = ref.watch(isAuthenticatedProvider);
    final org = signedIn ? ref.watch(profileProvider).profile?.organization : null;
    final orgId = org?.id ?? 0;
    final college = orgId > 0
        ? ref.watch(collegeClubsProvider(orgId)).valueOrNull ?? const <ClubSummary>[]
        : const <ClubSummary>[];
    final followed = <int>{
      if (signedIn)
        for (final c in ref.watch(followedClubsProvider).valueOrNull ?? const <ClubSummary>[])
          c.id,
      for (final c in college)
        if (c.isFollowing) c.id,
    };
    final where = state.meta?.where ?? ref.watch(discoverPlaceProvider).place;
    final plain = _filters.q.isEmpty &&
        _filters.topic == null &&
        _filters.interest == null;
    if (plain && state.meta != null && !state.capped) _all ??= state.total;

    final collegeName = collegeShortName(org?.name ?? '');
    final interestName = _filters.interest == null
        ? null
        : state.meta?.interests
            .where((i) => i.id == _filters.interest)
            .firstOrNull
            ?.name;

    // The chips: All, the person's college, the topics; a link's interest
    // shows as a picked chip of its own.
    final chips = <Widget>[
      MoaChip(
        key: const ValueKey('club-chip-all'),
        label: 'All',
        selected: plain && !_college,
        onTap: () {
          setState(() => _college = false);
          _apply(ClubFilters(q: _filters.q, place: _filters.place));
        },
      ),
      if (orgId > 0)
        MoaChip(
          key: const ValueKey('club-chip-college'),
          label: 'Your college',
          selected: _college,
          onTap: () => setState(() => _college = !_college),
        ),
      if (interestName != null)
        MoaChip(
          key: ValueKey('club-interest-${_filters.interest}'),
          label: interestName,
          selected: true,
          onTap: () => _apply(_filters.copyWith(interest: null)),
        ),
      for (final t in topics)
        MoaChip(
          key: ValueKey('club-topic-${t.slug}'),
          label: t.name,
          selected: !_college && _filters.topic == t.slug,
          onTap: () {
            setState(() => _college = false);
            _apply(_filters.withTopic(_filters.topic == t.slug ? null : t.slug));
          },
        ),
    ];

    MoaRowGroup collegeGroup(List<ClubSummary> clubs) => MoaRowGroup(
          key: const ValueKey('club-group-college'),
          label: 'At $collegeName · ${plural(clubs.length, 'club')}'.toUpperCase(),
          rows: [for (final c in clubs) _row(directoryClubOfSummary(c), followed)],
        );

    Widget body;
    final ScreenPhase phase;
    if (_college) {
      final q = _filters.q.toLowerCase();
      final rows = [
        for (final c in college)
          if (q.isEmpty || c.name.toLowerCase().contains(q)) c,
      ];
      phase = rows.isEmpty ? ScreenPhase.empty : ScreenPhase.content;
      body = rows.isEmpty ? _empty(narrowed: true) : _list([collegeGroup(rows)]);
    } else if (state.isLoading && state.items.isEmpty) {
      phase = ScreenPhase.loading;
      body = const ListSkeleton(rowHeight: 64);
    } else if (state.error != null && state.items.isEmpty) {
      phase = ScreenPhase.error;
      body = ErrorView(message: state.error, onRetry: notifier.load);
    } else if (state.items.isEmpty) {
      phase = ScreenPhase.empty;
      body = _empty(narrowed: !plain);
    } else {
      phase = ScreenPhase.content;
      // Unnarrowed: the college's clubs first, then the rest around the
      // place. Narrowed: one list, counted.
      final showCollege = plain && college.isNotEmpty;
      final collegeIds = {for (final c in college) c.id};
      final rest = [
        for (final c in state.items)
          if (!showCollege || !collegeIds.contains(c.id)) directoryClubOf(c),
      ];
      final city = where?.city?.trim() ?? '';
      final String? restLabel;
      if (!plain) {
        restLabel = '${formatTotal(state.total, capped: state.capped)} '
                '${state.total == 1 && !state.capped ? 'club' : 'clubs'}'
            .toUpperCase();
      } else if (city.isNotEmpty && (where?.isPlaced ?? false)) {
        restLabel = 'Around $city'.toUpperCase();
      } else {
        restLabel = showCollege ? 'MORE CLUBS' : null;
      }
      body = AppRefresh(
        onRefresh: () async {
          if (orgId > 0) ref.invalidate(collegeClubsProvider(orgId));
          await notifier.refresh();
        },
        child: _list([
          if (showCollege) collegeGroup(college),
          if (rest.isNotEmpty)
            MoaRowGroup(
              key: const ValueKey('discover-clubs-list'),
              label: restLabel,
              rows: [for (final c in rest) _row(c, followed)],
            ),
          PagedFooter(state: state, onLoadMore: notifier.loadMore, noun: 'clubs'),
        ]),
      );
    }

    return Scaffold(
      backgroundColor: context.moa.bg,
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaAppBar(title: 'Clubs', balanced: false, onBack: () => _back(context)),
          const SizedBox(height: MoaSpace.s8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
            child: MoaSearchField(
              key: const ValueKey('discover-club-search'),
              controller: _search,
              hint: _all == null ? 'Search clubs' : 'Search ${formatCount(_all!)} clubs',
              maxLength: maxSearchLength,
              onSubmitted: (q) => _apply(_filters.copyWith(q: q)),
            ),
          ),
          const SizedBox(height: MoaSpace.s16),
          MoaRail(
              key: const ValueKey('discover-club-chips'),
              height: 38,
              gap: MoaSpace.s8,
              children: chips),
          const SizedBox(height: MoaSpace.s16),
          Expanded(child: FadeSwitch(phase: phase, child: body)),
        ]),
      ),
    );
  }

  Widget _list(List<Widget> children) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(MoaSpace.s16, 0, MoaSpace.s16,
            MoaSpace.s16 + MediaQuery.paddingOf(context).bottom),
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: MoaSpace.s16),
            children[i],
          ],
        ],
      );

  Widget _empty({required bool narrowed}) => ListView(children: [
        MoaEmptyState(
          key: const ValueKey('discover-clubs-empty'),
          title: 'No clubs match',
          body: narrowed
              ? 'Try another topic or a shorter search.'
              : 'No clubs are listed here yet.',
          actionLabel: narrowed ? 'Clear search and filters' : 'Browse events',
          onAction: narrowed
              ? () {
                  setState(() => _college = false);
                  _apply(ClubFilters(place: _filters.place));
                }
              : () => context.push(findEventsLocation(EventFilters.none)),
        ),
      ]);

  void _back(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/explore');
    }
  }
}
