import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:flutter/material.dart';

/// Home › Following (Figma H2 "feed", 466:18970): "Your clubs" as a strip of
/// avatars, then their events and posts by time, ruled apart.
class HomeFollowingFeed extends StatelessWidget {
  const HomeFollowingFeed({
    super.key,
    required this.clubs,
    required this.items,
    this.footer,
    this.controller,
    this.physics,
  });

  /// [MoaClubBubble]s.
  final List<Widget> clubs;
  final List<Widget> items;
  final Widget? footer;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    const gutter = EdgeInsets.symmetric(horizontal: MoaSpace.s16);
    final children = <Widget>[
      if (clubs.isNotEmpty) ...[
        const Padding(padding: gutter, child: MoaEyebrow('Your clubs')),
        // Figma clips the strip at the gutter, not the screen's edge.
        Padding(
          key: const ValueKey('following-clubs'),
          padding: gutter,
          child: SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: clubs.length,
              separatorBuilder: (_, __) => const SizedBox(width: MoaSpace.s14),
              itemBuilder: (_, i) => clubs[i],
            ),
          ),
        ),
      ],
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const MoaFeedDivider(),
        Padding(padding: gutter, child: items[i]),
      ],
      if (footer != null) footer!,
    ];
    return ListView.separated(
      key: const ValueKey('following-feed'),
      controller: controller,
      physics: physics,
      padding: EdgeInsets.fromLTRB(0, MoaSpace.s20, 0, MoaSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(height: MoaSpace.s20),
      itemBuilder: (_, i) => children[i],
    );
  }
}

/// Home › Following with no clubs yet (Figma H3, 466:19164): a picture, what
/// the tab is for, "View clubs", and clubs to follow from where you are.
class HomeFollowingEmpty extends StatelessWidget {
  const HomeFollowingEmpty({
    super.key,
    required this.onViewClubs,
    this.suggestionsLabel = 'Popular near you',
    this.suggestions = const [],
    this.physics,
  });

  final VoidCallback? onViewClubs;
  final String suggestionsLabel;

  /// [MoaFollowRow]s; the last one without its divider.
  final List<Widget> suggestions;
  final ScrollPhysics? physics;

  static const illustration = 'assets/images/community_illustration.png';

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final children = <Widget>[
      const Center(child: Image(image: AssetImage(illustration), width: 183, height: 143)),
      Text("You're not following any clubs yet".toUpperCase(),
          textAlign: TextAlign.center, style: MoaType.sectionTitle.copyWith(color: c.ink)),
      Text('Follow clubs to see their events and updates here — first.',
          textAlign: TextAlign.center, style: MoaType.lede.copyWith(color: c.muted)),
      MoaButton(label: 'View clubs', onPressed: onViewClubs, variant: MoaButtonVariant.ink, expand: true),
      if (suggestions.isNotEmpty) ...[
        MoaEyebrow(suggestionsLabel),
        Container(
          key: const ValueKey('following-suggestions'),
          decoration: BoxDecoration(
            color: c.bg,
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: suggestions),
        ),
      ],
    ];
    return ListView.separated(
      key: const ValueKey('following-empty'),
      physics: physics,
      padding: EdgeInsets.fromLTRB(
          MoaSpace.s16, MoaSpace.s40, MoaSpace.s16, MoaSpace.s24 + MediaQuery.paddingOf(context).bottom),
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(height: MoaSpace.s20),
      itemBuilder: (_, i) => children[i],
    );
  }
}
