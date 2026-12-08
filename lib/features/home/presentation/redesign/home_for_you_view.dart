import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_next_event_card.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:flutter/material.dart';

/// Home's top (Figma H1 "header", 466:18736): the search bar that opens
/// search, the notifications bell, and the Discover / For you / Following
/// toggle.
class HomeHeaderBar extends StatelessWidget {
  const HomeHeaderBar({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
    required this.onSearch,
    required this.onBell,
    this.unread = false,
    this.onSignIn,
  });

  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onSelect;
  final VoidCallback onSearch;
  final VoidCallback? onBell;
  final bool unread;

  /// Signed out (Figma H5): an ink "Sign in" button instead of the bell,
  /// and the row is the search field's height (42).
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    // Figma: a 1 px soft shadow under the header (Elevation/Pill).
    return DecoratedBox(
      decoration: BoxDecoration(
          color: context.moa.bg, boxShadow: context.moaShadows.pill),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
            MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, MoaSpace.s16),
        child: Column(
          children: [
            SizedBox(
              height: onSignIn != null ? 42 : 48,
              child: Row(children: [
                Expanded(
                  child: MoaSearchField(
                    key: const ValueKey('home-search'),
                    hint: 'Search events, clubs, interests…',
                    readOnly: true,
                    onTap: onSearch,
                  ),
                ),
                const SizedBox(width: MoaSpace.s10),
                if (onSignIn != null)
                  MoaButton(
                    key: const ValueKey('home-sign-in'),
                    label: 'Sign in',
                    variant: MoaButtonVariant.ink,
                    size: MoaButtonSize.sm,
                    onPressed: onSignIn,
                  )
                else
                MoaAppBarAction(
                  icon: MoaIcons.bell,
                  onTap: onBell,
                  dot: unread,
                  semanticLabel:
                      unread ? 'Notifications, unread' : 'Notifications',
                ),
              ]),
            ),
            if (tabs.length > 1) ...[
              const SizedBox(height: MoaSpace.s12),
              MoaToggleTabs(
                  labels: tabs, selected: selected, onSelect: onSelect),
            ],
          ],
        ),
      ),
    );
  }
}

/// Home › For you (Figma H1 "feed", 466:18756): your next event, then the
/// events and posts picked for you, ruled apart.
class HomeForYouFeed extends StatelessWidget {
  const HomeForYouFeed({
    super.key,
    required this.items,
    this.nextEvent,
    this.liveBanner,
    this.agenda,
    this.pickedLabel = 'Picked for you',
    this.footer,
    this.controller,
    this.physics,
  });

  final MoaNextEventCard? nextEvent;

  /// Event day (Figma H4): the live banner above the next event, and the
  /// event's next sessions under it.
  final Widget? liveBanner;
  final Widget? agenda;
  final String pickedLabel;
  final List<Widget> items;

  /// A spinner while the next page loads.
  final Widget? footer;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[
      if (liveBanner != null) liveBanner!,
      if (nextEvent != null) ...[
        if (liveBanner == null) const MoaEyebrow('Your next event'),
        nextEvent!,
      ],
      if (agenda != null) ...[
        const MoaEyebrow('Next on stage'),
        agenda!,
      ],
      MoaEyebrow(pickedLabel),
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const MoaFeedDivider(),
        items[i],
      ],
      if (footer != null) footer!,
    ];
    return ListView.separated(
      controller: controller,
      physics: physics,
      padding: EdgeInsets.fromLTRB(
        MoaSpace.s16,
        MoaSpace.s20,
        MoaSpace.s16,
        MoaSpace.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      itemCount: children.length,
      separatorBuilder: (_, __) => const SizedBox(height: MoaSpace.s20),
      itemBuilder: (_, i) => children[i],
    );
  }
}
