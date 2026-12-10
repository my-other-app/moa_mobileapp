import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_button.dart';
import 'moa_icon.dart';

/// Figma "App Bar Action" (421:1693): 48x48, ink border, 8 radius, a 24 px
/// icon; optional unread dot (9x9, badge fill, 2 px surface ring).
class MoaAppBarAction extends StatelessWidget {
  const MoaAppBarAction({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.dot = false,
  });

  final MoaIcons icon;
  final VoidCallback? onTap;
  final String semanticLabel;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Stack(
            children: [
              Positioned(left: 11, top: 11, child: MoaIcon(icon, size: 24, color: c.ink)),
              if (dot)
                Positioned(
                  left: 27,
                  top: 7,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: c.badge,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.bg, width: 2, strokeAlign: BorderSide.strokeAlignOutside),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Figma "Toggle Tabs" (463:2307): equal options 52 tall, Bebas 26; the chosen
/// one lime with an ink-surface border, the rest surface with an ink border.
class MoaToggleTabs extends StatelessWidget {
  const MoaToggleTabs({super.key, required this.labels, required this.selected, required this.onSelect});

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: MoaSpace.s12),
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                onTap: () => onSelect(i),
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s8),
                  decoration: BoxDecoration(
                    color: i == selected ? c.accent : c.bg,
                    border: Border.all(color: i == selected ? c.inkSurface : c.ink),
                    borderRadius: BorderRadius.circular(MoaRadius.md),
                  ),
                  // Figma fits "EVENTS · 14" to the last letter (its
                  // tracking after it doesn't count): never wrap.
                  child: OverflowBox(
                    maxWidth: double.infinity,
                    child: Text(
                      labels[i].toUpperCase(),
                      maxLines: 1,
                      softWrap: false,
                      style: MoaType.cardTitle.copyWith(color: i == selected ? c.onAccent : c.muted),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Section label above a feed block ("YOUR NEXT EVENT").
class MoaEyebrow extends StatelessWidget {
  const MoaEyebrow(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: MoaType.cardKicker.copyWith(color: context.moa.muted));
}

/// The feed's divider: a 96 px ink rule, centred.
class MoaFeedDivider extends StatelessWidget {
  const MoaFeedDivider({super.key});

  @override
  Widget build(BuildContext context) =>
      Center(child: Container(width: 96, height: 1, color: context.moa.ink));
}

/// A round club logo (Figma "Club Logo Art"); [image] null draws the sunken
/// placeholder.
class MoaLogo extends StatelessWidget {
  const MoaLogo({super.key, required this.image, this.size = 48});
  final ImageProvider? image;
  final double size;

  @override
  Widget build(BuildContext context) => ClipOval(
        child: Container(
          width: size,
          height: size,
          color: context.moa.sunken,
          child: image == null ? null : Image(image: image!, fit: BoxFit.cover),
        ),
      );
}

/// Figma "Event Post" (463:2315): an event in the Home feed. Optional
/// "Registration closes in" strip, club logo + title + club + share, square
/// poster (8 radius), a "Type ✷ Format ✷ Fee ✷ Days" line and an ink CTA.
class MoaEventPost extends StatelessWidget {
  const MoaEventPost({
    super.key,
    required this.title,
    required this.club,
    required this.meta,
    required this.onOpen,
    this.logo,
    this.poster,
    this.closesIn,
    this.onShare,
    this.ctaLabel = 'Take a closer look',
  });

  final String title;
  final String club;

  /// "Hackathon  ✷  In person  ✷  ₹499  ✷  2 days".
  final String meta;
  final VoidCallback? onOpen;
  final ImageProvider? logo;
  final ImageProvider? poster;

  /// "Registration closes in 07 h 32 min"; null hides the strip.
  final String? closesIn;
  final VoidCallback? onShare;
  final String ctaLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return GestureDetector(
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (closesIn != null) ...[
            Container(
              height: 33,
              padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s10),
              decoration: BoxDecoration(color: c.vfBadBg, borderRadius: BorderRadius.circular(MoaRadius.sm)),
              child: Row(children: [
                MoaIcon(MoaIcons.clock, size: 14, color: c.vfBadInk),
                const SizedBox(width: MoaSpace.s8),
                Expanded(child: Text(closesIn!, maxLines: 1, style: MoaType.bodyRelaxed.copyWith(color: c.vfBadInk))),
              ]),
            ),
            const SizedBox(height: MoaSpace.s12),
          ],
          SizedBox(
            height: 48,
            child: Row(children: [
              MoaLogo(image: logo),
              const SizedBox(width: MoaSpace.s12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: MoaType.postTitle.copyWith(color: c.ink)),
                    const SizedBox(height: MoaSpace.s2),
                    Text(club, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
                  ],
                ),
              ),
              const SizedBox(width: MoaSpace.s12),
              Semantics(
                button: true,
                label: 'Share',
                child: GestureDetector(onTap: onShare, child: MoaIcon(MoaIcons.externalLink, size: 22, color: c.ink)),
              ),
            ]),
          ),
          const SizedBox(height: MoaSpace.s12),
          // Figma: square up to 361 tall (iOS 393), then 361 on wider
          // phones (Android 412: 380x361, H1A).
          LayoutBuilder(
            builder: (_, box) => SizedBox(
              height: box.maxWidth.clamp(0.0, 361.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(MoaRadius.md),
                child: Container(
                  color: c.sunken,
                  child: poster == null ? null : Image(image: poster!, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
          const SizedBox(height: MoaSpace.s12),
          Text(
            meta,
            style: MoaType.bodyRelaxed.copyWith(color: c.ink),
            // The ✷ comes from the symbols fallback, whose taller metrics
            // would grow the line: hold it to the style's 21 px.
            strutStyle: StrutStyle.fromTextStyle(MoaType.bodyRelaxed, forceStrutHeight: true),
          ),
          const SizedBox(height: MoaSpace.s12),
          MoaButton(label: ctaLabel, onPressed: onOpen, variant: MoaButtonVariant.ink, expand: true),
        ],
      ),
    );
  }
}

/// Figma "Club Post Card" (463:2342): a club's post in the feed.
class MoaClubPostCard extends StatelessWidget {
  const MoaClubPostCard({
    super.key,
    required this.title,
    required this.byline,
    required this.body,
    required this.onOpen,
    this.logo,
  });

  final String title;

  /// "IEDC CET · 1 hour ago".
  final String byline;
  final String body;
  final VoidCallback? onOpen;
  final ImageProvider? logo;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(MoaSpace.s14),
        decoration: BoxDecoration(
          color: c.bg,
          border: Border.all(color: c.ink),
          borderRadius: BorderRadius.circular(MoaRadius.md),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              MoaLogo(image: logo, size: 40),
              const SizedBox(width: MoaSpace.s10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: MoaType.buttonMd.copyWith(color: c.ink)),
                  Text(byline, maxLines: 1, style: MoaType.postByline.copyWith(color: c.muted)),
                ]),
              ),
              const SizedBox(width: MoaSpace.s10),
              MoaIcon(MoaIcons.externalLink, size: 20, color: c.ink),
            ]),
            const SizedBox(height: MoaSpace.s10),
            Text(body, maxLines: 3, overflow: TextOverflow.ellipsis,
                style: MoaType.bodyRelaxed.copyWith(color: c.ink)),
          ],
        ),
      ),
    );
  }
}
