import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:flutter/material.dart';

/// One cell of X1's week strip.
typedef ExploreDay = ({String weekday, String day, bool today, bool busy, VoidCallback? onTap, String label});

/// The Explore tab's head (Figma X1 "header"): EXPLORE and the calendar
/// button, the search (a tap opens search) and the filters button, and the
/// EVENTS / CLUBS / PEOPLE toggle.
class ExploreHeader extends StatelessWidget {
  const ExploreHeader({
    super.key,
    required this.onCalendar,
    required this.onSearch,
    required this.onFilters,
    required this.tab,
    required this.onTab,
  });

  final VoidCallback? onCalendar;
  final VoidCallback? onSearch;
  final VoidCallback? onFilters;
  final int tab;
  final ValueChanged<int> onTab;

  static const tabs = ['Events', 'Clubs', 'People'];

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 48,
        child: Row(children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text('EXPLORE', style: MoaType.displayL.copyWith(color: c.ink)),
            ),
          ),
          MoaAppBarAction(
            key: const ValueKey('explore-calendar'),
            icon: MoaIcons.calendar,
            onTap: onCalendar,
            semanticLabel: 'Calendar',
          ),
        ]),
      ),
      const SizedBox(height: MoaSpace.s12),
      SizedBox(
        height: 48,
        child: Row(children: [
          Expanded(
            child: MoaSearchField(
              key: const ValueKey('explore-search'),
              hint: 'Search events, clubs, people…',
              readOnly: true,
              onTap: onSearch,
            ),
          ),
          const SizedBox(width: MoaSpace.s10),
          MoaAppBarAction(
            key: const ValueKey('explore-filters'),
            icon: MoaIcons.slidersHorizontal,
            onTap: onFilters,
            semanticLabel: 'Filters',
          ),
        ]),
      ),
      const SizedBox(height: MoaSpace.s12),
      MoaToggleTabs(labels: [for (final t in tabs) t.toUpperCase()], selected: tab, onSelect: onTab),
    ]);
  }
}

/// Explore › Events (Figma X1 512:19052): the head, THIS WEEK's day strip,
/// the type chips, HAPPENING THIS WEEK as event rows with "See all N
/// events", and BROWSE BY TOPIC as a two-column grid. Plain data: the page
/// ([ExplorePage]) feeds it, the golden passes Figma's copy.
class ExploreView extends StatelessWidget {
  const ExploreView({
    super.key,
    required this.header,
    required this.days,
    this.onCalendar,
    required this.chips,
    required this.listTitle,
    this.listSubtitle,
    required this.events,
    this.seeAllLabel,
    this.onSeeAll,
    this.topics = const [],
    this.onSeeAllTopics,
    this.controller,
    this.physics,
    this.bottom = 116,
  });

  final Widget header;
  final List<ExploreDay> days;
  final VoidCallback? onCalendar;
  final List<Widget> chips;
  final String listTitle;
  final String? listSubtitle;

  /// Event rows; or a single loading / empty / error block.
  final List<Widget> events;
  final String? seeAllLabel;
  final VoidCallback? onSeeAll;
  final List<Widget> topics;
  final VoidCallback? onSeeAllTopics;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  /// Room under the content for the floating tab bar.
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    const gutter = EdgeInsets.symmetric(horizontal: MoaSpace.s16);
    final children = <Widget>[
      Padding(padding: gutter, child: header),
      Column(key: const ValueKey('explore-week'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        MoaSectionHead(title: 'This week', onSeeAll: onCalendar, seeAllLabel: 'Calendar'),
        const SizedBox(height: MoaSpace.s12),
        Padding(
          padding: gutter,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (final d in days)
              MoaDayCell(
                weekday: d.weekday,
                day: d.day,
                selected: d.today,
                dot: d.busy,
                onTap: d.onTap,
                semanticLabel: d.label,
              ),
          ]),
        ),
      ]),
      if (chips.isNotEmpty) MoaRail(key: const ValueKey('explore-types'), height: 38, gap: MoaSpace.s8, children: chips),
      Padding(
        key: const ValueKey('explore-events'),
        padding: gutter,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(
            header: true,
            child: Text(listTitle.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: MoaType.sectionTitle.copyWith(color: c.ink)),
          ),
          if (listSubtitle != null) ...[
            const SizedBox(height: MoaSpace.s2),
            Text(listSubtitle!, key: const ValueKey('explore-events-count'), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
          ],
          for (var i = 0; i < events.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: MoaSpace.s16),
              Container(height: 1, color: c.line),
            ],
            const SizedBox(height: MoaSpace.s16),
            events[i],
          ],
          if (seeAllLabel != null) ...[
            const SizedBox(height: MoaSpace.s16),
            MoaButton(
              key: const ValueKey('explore-see-all'),
              label: seeAllLabel!,
              onPressed: onSeeAll,
              variant: MoaButtonVariant.ghost,
              expand: true,
            ),
          ],
        ]),
      ),
      if (topics.isNotEmpty)
        Column(key: const ValueKey('explore-topics'), crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MoaSectionHead(title: 'Browse by topic', onSeeAll: onSeeAllTopics),
          for (var i = 0; i < topics.length; i += 2) ...[
            const SizedBox(height: MoaSpace.s12),
            Padding(
              padding: gutter,
              child: Row(children: [
                Expanded(child: topics[i]),
                const SizedBox(width: MoaSpace.s12),
                Expanded(child: i + 1 < topics.length ? topics[i + 1] : const SizedBox.shrink()),
              ]),
            ),
          ],
        ]),
    ];
    return ListView.separated(
      controller: controller,
      physics: physics,
      padding: EdgeInsets.fromLTRB(0, MoaSpace.s8, 0, bottom + MediaQuery.paddingOf(context).bottom),
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(height: MoaSpace.s24),
      itemBuilder: (_, i) => children[i],
    );
  }
}
