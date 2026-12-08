import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:flutter/material.dart';

/// Home › Discover (Figma H0 "feed", 478:18558): where the page is about,
/// WHAT'S ON in numbers, quick filters, events as posts with "See all N
/// events", topics as tiles and the popular clubs. Plain data: the page
/// ([DiscoverFeedPage]) feeds it from the repositories, the golden from
/// Figma's copy.
class HomeDiscoverFeed extends StatelessWidget {
  const HomeDiscoverFeed({
    super.key,
    required this.place,
    required this.onPlace,
    required this.counts,
    required this.quickFilters,
    required this.events,
    this.seeAllEventsLabel,
    this.onSeeAllEvents,
    this.topics = const [],
    this.onSeeAllTopics,
    this.clubs = const [],
    this.onSeeAllClubs,
    this.top,
    this.empty,
    this.controller,
    this.physics,
  });

  final String place;
  final VoidCallback? onPlace;

  /// "18 events · 6 clubs near you this month".
  final String counts;
  final List<Widget> quickFilters;
  final List<Widget> events;
  final String? seeAllEventsLabel;
  final VoidCallback? onSeeAllEvents;
  final List<Widget> topics;
  final VoidCallback? onSeeAllTopics;
  final List<Widget> clubs;
  final VoidCallback? onSeeAllClubs;

  /// Above everything (the at-the-event banner).
  final Widget? top;

  /// Instead of the events, when there are none.
  final Widget? empty;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  static const _sectionGap = 28.0;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    const gutter = EdgeInsets.symmetric(horizontal: MoaSpace.s16);
    final children = <Widget>[
      if (top != null) top!,
      Padding(
        padding: gutter,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          MoaLocationChip(key: const ValueKey('discover-home-where'), label: place, onTap: onPlace),
          const SizedBox(height: MoaSpace.s14),
          Semantics(
            header: true,
            child: Text("WHAT'S ON", style: MoaType.displayL.copyWith(color: c.ink)),
          ),
          const SizedBox(height: MoaSpace.s2),
          Text(counts, key: const ValueKey('discover-home-counts'), maxLines: 2, overflow: TextOverflow.ellipsis,
              style: MoaType.lede.copyWith(color: c.muted)),
        ]),
      ),
      if (quickFilters.isNotEmpty) MoaRail(key: const ValueKey('discover-home-quick'), height: 40, gap: MoaSpace.s10, children: quickFilters),
      if (events.isEmpty && empty != null) Padding(padding: gutter, child: empty!),
      if (events.isNotEmpty)
        Padding(
          key: const ValueKey('discover-home-events'),
          padding: gutter,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < events.length; i++) ...[
              if (i > 0) ...[
                const SizedBox(height: MoaSpace.s20),
                Container(height: 1, color: c.line),
                const SizedBox(height: MoaSpace.s20),
              ],
              events[i],
            ],
            if (seeAllEventsLabel != null) ...[
              const SizedBox(height: MoaSpace.s20),
              MoaButton(
                label: seeAllEventsLabel!,
                onPressed: onSeeAllEvents,
                variant: MoaButtonVariant.ghost,
                expand: true,
              ),
            ],
          ]),
        ),
      if (topics.isNotEmpty)
        Column(key: const ValueKey('browse-by-topic'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaSectionHead(title: 'Browse by topic', onSeeAll: onSeeAllTopics),
          const SizedBox(height: MoaSpace.s14),
          MoaRail(height: 200, children: topics),
        ]),
      if (clubs.isNotEmpty)
        Column(key: const ValueKey('discover-home-clubs'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaSectionHead(title: 'Popular clubs', onSeeAll: onSeeAllClubs),
          const SizedBox(height: MoaSpace.s14),
          MoaRail(height: 196, children: clubs),
        ]),
    ];
    return ListView.separated(
      controller: controller,
      physics: physics,
      padding: EdgeInsets.fromLTRB(0, MoaSpace.s16, 0, _sectionGap + MediaQuery.paddingOf(context).bottom),
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(height: _sectionGap),
      itemBuilder: (_, i) => children[i],
    );
  }
}
