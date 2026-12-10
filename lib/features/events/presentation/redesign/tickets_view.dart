// My tickets (Figma T1 546:23334, dark 546:23575): the title, search,
// Upcoming / Past / Saved, the next ticket as a card, then the rest as rows.
import 'dart:ui' show ImageFilter;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/core/design/widgets/moa_empty.dart';
import 'package:flutter/material.dart';

/// T1's "next up" card: the poster (170 tall) with a countdown pill, the
/// kicker, title, when and where, Show ticket and Directions.
class MoaTicketNextCard extends StatelessWidget {
  const MoaTicketNextCard({
    super.key,
    required this.poster,
    this.countdown,
    this.kicker = 'Next up',
    required this.title,
    this.meta,
    required this.onShowTicket,
    this.onDirections,
    this.onTap,
    this.showTicketLabel = 'Show ticket',
  });

  final Widget poster;
  final String? countdown;
  final String kicker;
  final String title;
  final String? meta;
  final VoidCallback? onShowTicket;

  /// Null hides Directions (online, or no place).
  final VoidCallback? onDirections;
  final VoidCallback? onTap;
  final String showTicketLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.bg,
          border: Border.all(color: c.ink),
          borderRadius: BorderRadius.circular(MoaRadius.xl),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            height: 170,
            child: Stack(fit: StackFit.expand, children: [
              poster,
              if (countdown != null)
                Positioned(
                  left: 12,
                  top: 12,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(MoaRadius.md),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        color: c.bg,
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          MoaIcon(MoaIcons.clock, size: 14, color: c.ink),
                          const SizedBox(width: 6),
                          Text(countdown!,
                              style: MoaType.small.copyWith(
                                  color: c.ink,
                                  height: 18 / 13,
                                  fontWeight: FontWeight.w600,
                                  fontVariations: const [FontVariation('wght', 600)]).opsz),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(MoaSpace.s16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(kicker.toUpperCase(), style: MoaType.cardKicker.copyWith(color: c.muted, height: 16 / 12)),
              const SizedBox(height: MoaSpace.s8),
              Text(title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MoaType.nameL.copyWith(color: c.ink, height: 27 / 18)),
              if (meta != null) ...[
                const SizedBox(height: MoaSpace.s8),
                Row(children: [
                  MoaIcon(MoaIcons.calendar, size: 14, color: c.muted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(meta!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
                  ),
                ]),
              ],
              const SizedBox(height: MoaSpace.s8 + 6),
              Row(children: [
                Expanded(
                  child: MoaButton(
                    key: const ValueKey('ticket-next-show'),
                    label: showTicketLabel,
                    icon: MoaIcons.qrCode,
                    variant: MoaButtonVariant.ink,
                    expand: true,
                    onPressed: onShowTicket,
                  ),
                ),
                if (onDirections != null) ...[
                  const SizedBox(width: MoaSpace.s8),
                  MoaButton(label: 'Directions', variant: MoaButtonVariant.ghost, onPressed: onDirections),
                ],
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// The title, search and Upcoming / Past / Saved, 16 apart.
class TicketsHeader extends StatelessWidget {
  const TicketsHeader({
    super.key,
    this.search,
    this.onSearch,
    this.onSearchTap,
    required this.tab,
    required this.onTab,
  });

  final TextEditingController? search;
  final ValueChanged<String>? onSearch;

  /// Set: the field doesn't take text; a tap opens the search.
  final VoidCallback? onSearchTap;
  final int tab;
  final ValueChanged<int> onTab;

  static const tabs = ['Upcoming', 'Past', 'Saved'];

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('My tickets', style: MoaType.displayL.copyWith(color: c.ink)),
      const SizedBox(height: MoaSpace.s16),
      MoaSearchField(
        hint: 'Search your tickets',
        controller: search,
        actionLabel: 'Search',
        readOnly: onSearchTap != null,
        onTap: onSearchTap,
        onAction: onSearchTap ?? (onSearch == null ? null : () => onSearch!(search?.text ?? '')),
        onSubmitted: onSearch,
      ),
      const SizedBox(height: MoaSpace.s16),
      MoaToggleTabs(labels: [for (final t in tabs) t.toUpperCase()], selected: tab, onSelect: onTab),
    ]);
  }
}

/// The page above the tab bar. [content] is the selected tab's list
/// (cards, rows, notes), placed under the toggle.
class TicketsView extends StatelessWidget {
  const TicketsView({
    super.key,
    this.search,
    this.onSearch,
    required this.tab,
    required this.onTab,
    required this.content,
    this.controller,
    this.physics,
    this.bottom = 116,
  });

  final TextEditingController? search;
  final ValueChanged<String>? onSearch;
  final int tab;
  final ValueChanged<int> onTab;
  final List<Widget> content;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  /// Room for the floating tab bar.
  final double bottom;

  static const tabs = TicketsHeader.tabs;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final children = <Widget>[
      TicketsHeader(search: search, onSearch: onSearch, tab: tab, onTab: onTab),
      ...content,
    ];
    return ColoredBox(
      color: c.bg,
      child: ListView.separated(
        controller: controller,
        physics: physics,
        padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, bottom),
        itemCount: children.length,
        separatorBuilder: (_, __) => const SizedBox(height: MoaSpace.s16),
        itemBuilder: (_, i) => children[i],
      ),
    );
  }
}

/// "LATER" and its rows, 4 apart.
class TicketsGroup extends StatelessWidget {
  const TicketsGroup({super.key, required this.label, required this.rows});

  final String label;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(label.toUpperCase(), style: MoaType.cardKicker.copyWith(color: c.muted, height: 16 / 12)),
      for (final r in rows) ...[const SizedBox(height: MoaSpace.s4), r],
    ]);
  }
}

/// T2 (Figma 546:23602): "No tickets yet", Explore events, and "See N saved
/// events" when there are any ([savedCount] null: some, count unknown; 0:
/// none, no link).
class TicketsEmptyView extends StatelessWidget {
  const TicketsEmptyView({super.key, this.savedCount, required this.onExplore, this.onSaved});

  static const exploreKey = ValueKey('tickets-empty-explore');
  static const savedKey = ValueKey('tickets-empty-saved');

  final int? savedCount;
  final VoidCallback onExplore;
  final VoidCallback? onSaved;

  @override
  Widget build(BuildContext context) {
    final n = savedCount;
    return MoaEmptyState(
      title: 'No tickets yet',
      body: 'Events you register for show up here, with a QR ready for the door — even offline.',
      actionLabel: 'Explore events',
      actionKey: exploreKey,
      onAction: onExplore,
      linkLabel: onSaved == null || n == 0
          ? null
          : n == null
              ? 'See your saved events'
              : 'See $n saved event${n == 1 ? '' : 's'}',
      linkIcon: MoaIcons.bookmark,
      linkKey: savedKey,
      onLink: onSaved,
    );
  }
}

/// T5's lime "2 certificates ready" card: a certificate thumb, the count and
/// where they're from, a chevron; opens My certificates.
class MoaCertificatesReadyCard extends StatelessWidget {
  const MoaCertificatesReadyCard({super.key, required this.thumb, required this.title, this.subtitle, this.onTap});

  static const cardKey = ValueKey('certificates-ready');

  final Widget thumb;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: cardKey,
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(MoaSpace.s14),
          decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.xl)),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(MoaRadius.sm),
              child: SizedBox(width: 64, height: 46, child: thumb),
            ),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: MoaType.postTitle.copyWith(color: c.onAccent, height: 19 / 15)),
                if (subtitle != null) ...[
                  const SizedBox(height: MoaSpace.s2),
                  Text(subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MoaType.postByline.copyWith(color: c.onAccent)),
                ],
              ]),
            ),
            const SizedBox(width: MoaSpace.s12),
            MoaIcon(MoaIcons.chevronRight, size: 20, color: c.onAccent),
          ]),
        ),
      ),
    );
  }
}

/// "NOVEMBER" over a month's rows.
class PastMonthLabel extends StatelessWidget {
  const PastMonthLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) =>
      Text(label.toUpperCase(), style: MoaType.cardKicker.copyWith(color: context.moa.muted, height: 16 / 12));
}

/// A small certificate stand-in for [MoaCertificatesReadyCard]'s thumb: cream
/// paper, a dark pattern strip, a teal frame.
class MoaCertificateThumb extends StatelessWidget {
  const MoaCertificateThumb({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFFFFBEF),
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(width: 9, child: ColoredBox(color: Color(0xFF2C333D))),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: DecoratedBox(
              decoration: BoxDecoration(border: Border.all(color: const Color(0x441FA88A))),
            ),
          ),
        ),
      ]),
    );
  }
}
