import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_icon.dart';

/// Figma "Location Chip" (H0): lime, ink border, 8 radius; a map pin, the
/// place and a chevron. Opens the place picker.
class MoaLocationChip extends StatelessWidget {
  const MoaLocationChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon = MoaIcons.mapPin,
    this.labelKey = const ValueKey('discover-home-place'),
  });

  final Key? labelKey;

  final String label;
  final VoidCallback? onTap;
  final MoaIcons icon;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    // The chip stays lime in dark too, with the ink that reads on lime.
    final ink = c.onAccent;
    return Semantics(
      button: true,
      label: '$label. Change',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 33,
          padding: const EdgeInsets.fromLTRB(MoaSpace.s8, 0, MoaSpace.s12, 0),
          decoration: BoxDecoration(
            color: c.accent,
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            MoaIcon(icon, size: 18, color: ink),
            const SizedBox(width: MoaSpace.s6),
            Flexible(
              child: Text(label, key: labelKey, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: MoaType.labelStrong.copyWith(color: ink)),
            ),
            const SizedBox(width: MoaSpace.s6),
            MoaIcon(MoaIcons.chevronDown, size: 16, color: ink),
          ]),
        ),
      ),
    );
  }
}

/// The colour pairs of Figma's `topic/*` variables (a tint and its ink).
enum MoaTopicTone { red, purple, teal, blue, pink }

extension MoaTopicToneColors on MoaTopicTone {
  (Color, Color) colors(MoaColors c) => switch (this) {
        MoaTopicTone.red => (c.topicRed100, c.topicRed800),
        MoaTopicTone.purple => (c.topicPurple100, c.topicPurple800),
        MoaTopicTone.teal => (c.topicTeal100, c.topicTeal800),
        MoaTopicTone.blue => (c.topicBlue100, c.topicBlue800),
        MoaTopicTone.pink => (c.topicPink100, c.topicPink800),
      };
}

/// Figma "Quick Filter Chip" (H0): 40 tall, surface + ink border, a 26 px
/// tinted well with a 14 px icon, then the label.
class MoaQuickFilterChip extends StatelessWidget {
  const MoaQuickFilterChip({
    super.key,
    required this.label,
    required this.icon,
    required this.tone,
    required this.onTap,
  });

  final String label;
  final MoaIcons icon;
  final MoaTopicTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final (well, wellInk) = tone.colors(c);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.fromLTRB(MoaSpace.s6, 0, MoaSpace.s14, 0),
          decoration: BoxDecoration(
            color: c.bg,
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: well, borderRadius: BorderRadius.circular(MoaRadius.sm)),
              child: MoaIcon(icon, size: 14, color: wellInk),
            ),
            const SizedBox(width: MoaSpace.s8),
            Text(label, maxLines: 1, style: MoaType.labelStrong.copyWith(color: c.ink)),
          ]),
        ),
      ),
    );
  }
}

/// Figma "section head" (H0): a Bebas 30 title and "See all ›".
class MoaSectionHead extends StatelessWidget {
  const MoaSectionHead({super.key, required this.title, this.onSeeAll, this.seeAllLabel = 'See all'});

  final String title;
  final VoidCallback? onSeeAll;
  final String seeAllLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
      child: SizedBox(
        height: 30,
        child: Row(children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: MoaType.sectionTitle.copyWith(color: c.ink)),
            ),
          ),
          if (onSeeAll != null) ...[
            const SizedBox(width: MoaSpace.s8),
            Semantics(
              button: true,
              label: '$seeAllLabel, $title',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSeeAll,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(seeAllLabel, style: MoaType.labelStrong.copyWith(color: c.ink)),
                  const SizedBox(width: MoaSpace.s2),
                  MoaIcon(MoaIcons.chevronRight, size: 18, color: c.ink),
                ]),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

/// Figma "Topic Tile" (H0): 150x200, 16 radius, the topic's art filling it,
/// its name (Bebas 26) and "N upcoming events" at the foot.
class MoaTopicTile extends StatelessWidget {
  const MoaTopicTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.art,
    this.tint,
    this.width = 150,
    this.height = 200,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final ImageProvider? art;

  /// H0's rail tile is 150x200; X1's grid tile 174x232 (width infinite to
  /// fill a grid cell).
  final double width;
  final double height;

  /// The tile's wash when there is no art (the topic's colour).
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: [title, if (subtitle != null) subtitle!].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(MoaRadius.xl),
          child: Container(
            width: width,
            height: height,
            color: tint ?? c.topicTile,
            child: Stack(fit: StackFit.expand, children: [
              if (art != null) Image(image: art!, fit: BoxFit.cover),
              Positioned(
                left: MoaSpace.s14,
                right: MoaSpace.s14,
                bottom: MoaSpace.s14,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: MoaType.tileTitle.copyWith(color: c.topicInk)),
                  if (subtitle != null) ...[
                    const SizedBox(height: MoaSpace.s2),
                    Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: MoaType.chipCount.copyWith(color: c.topicInk)),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Figma "Popular Club Card" (H0): 296 wide, ink border, 16 radius; logo +
/// name, place, topics, "212 followers · 2 upcoming".
class MoaPopularClubCard extends StatelessWidget {
  const MoaPopularClubCard({
    super.key,
    required this.name,
    required this.onTap,
    this.logo,
    this.place,
    this.topics,
    required this.stats,
  });

  final String name;
  final VoidCallback? onTap;
  final ImageProvider? logo;
  final String? place;
  final String? topics;
  final String stats;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 296,
        padding: const EdgeInsets.all(MoaSpace.s20),
        decoration: BoxDecoration(
          color: c.bg,
          border: Border.all(color: c.ink),
          borderRadius: BorderRadius.circular(MoaRadius.xl),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            height: 56,
            child: Row(children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: c.sunken,
                  border: Border.all(color: c.line),
                  borderRadius: BorderRadius.circular(MoaRadius.modal),
                ),
                clipBehavior: Clip.antiAlias,
                child: logo == null ? null : Image(image: logo!, fit: BoxFit.cover),
              ),
              const SizedBox(width: MoaSpace.s14),
              Expanded(
                child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: MoaType.nameL.copyWith(color: c.ink)),
              ),
            ]),
          ),
          if (place != null) ...[
            const SizedBox(height: MoaSpace.s12),
            Row(children: [
              MoaIcon(MoaIcons.mapPin, size: 16, color: c.muted),
              const SizedBox(width: MoaSpace.s6),
              Expanded(
                child: Text(place!, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
              ),
            ]),
          ],
          if (topics != null) ...[
            const SizedBox(height: MoaSpace.s12),
            Text(topics!, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: MoaType.bodyRelaxed.copyWith(color: c.ink),
                strutStyle: StrutStyle.fromTextStyle(MoaType.bodyRelaxed, forceStrutHeight: true)),
          ],
          const SizedBox(height: MoaSpace.s12),
          SizedBox(
            height: 20,
            child: Text(stats, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: MoaType.bodyStrong.copyWith(color: c.ink)),
          ),
        ]),
      ),
    );
  }
}

/// A row that scrolls sideways under a [MoaSectionHead] (16 gutter).
class MoaRail extends StatelessWidget {
  const MoaRail({super.key, required this.height, required this.children, this.gap = MoaSpace.s12});

  final double height;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16),
          itemCount: children.length,
          separatorBuilder: (_, __) => SizedBox(width: gap),
          itemBuilder: (_, i) => children[i],
        ),
      );
}

/// Figma "Day Cell" (X1 week strip): 44x68, 8 radius, ink border; the
/// weekday (DM Sans 11 bold, 8% tracking) over the day (Bebas 28), and a
/// 5 px dot under them when the day has events. Today is lime.
class MoaDayCell extends StatelessWidget {
  const MoaDayCell({
    super.key,
    required this.weekday,
    required this.day,
    this.selected = false,
    this.dot = false,
    this.onTap,
    this.semanticLabel,
  });

  final String weekday;
  final String day;
  final bool selected;
  final bool dot;
  final VoidCallback? onTap;
  final String? semanticLabel;

  static final _weekdayStyle = MoaType.caption.copyWith(
    fontSize: 11,
    height: 1,
    fontWeight: FontWeight.w700,
    fontVariations: const [FontVariation('wght', 700)],
    letterSpacing: 0.88,
  ).opsz;
  static final _dayStyle = MoaType.displayL.copyWith(fontSize: 28, height: 0.9, letterSpacing: 0);

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final fg = selected ? c.onAccent : c.ink;
    return Semantics(
      button: onTap != null,
      selected: selected,
      label: semanticLabel ?? '$weekday $day',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 68,
          decoration: BoxDecoration(
            color: selected ? c.accent : c.bg,
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(weekday, maxLines: 1, style: _weekdayStyle.copyWith(color: selected ? c.onAccent : c.muted)),
            const SizedBox(height: MoaSpace.s2),
            Text(day, maxLines: 1, style: _dayStyle.copyWith(color: fg)),
            if (dot) ...[
              const SizedBox(height: MoaSpace.s2),
              Container(width: 5, height: 5, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
            ],
          ]),
        ),
      ),
    );
  }
}
