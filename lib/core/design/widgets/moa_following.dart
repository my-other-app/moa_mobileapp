import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_button.dart';

/// A club's round logo, or its initials on the sunken disc when it has
/// none (Figma "Club Logo Art" / "Org Logo"). [ring] draws Figma's 3 px
/// accent ring (inside the disc).
class MoaClubAvatar extends StatelessWidget {
  const MoaClubAvatar({super.key, required this.name, this.logo, this.size = 56, this.ring = false});

  final String name;
  final ImageProvider? logo;
  final double size;
  final bool ring;

  static String initials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '';
    if (words.length == 1) return words.first.characters.take(2).toString().toUpperCase();
    return (words[0].characters.first + words[1].characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    if (logo == null) {
      return Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.sunken, shape: BoxShape.circle, border: Border.all(color: c.line)),
        child: Text(initials(name), style: MoaType.bodyStrong.copyWith(color: c.ink)),
      );
    }
    return Container(
      width: size,
      height: size,
      foregroundDecoration:
          ring ? BoxDecoration(shape: BoxShape.circle, border: Border.all(color: c.linkText, width: 3)) : null,
      decoration: BoxDecoration(color: c.sunken, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: Image(image: logo!, fit: BoxFit.cover),
    );
  }
}

/// One club in Following's "Your clubs" strip: the avatar and its name.
class MoaClubBubble extends StatelessWidget {
  const MoaClubBubble({super.key, required this.name, required this.onTap, this.logo, this.ring = false});

  final String name;
  final VoidCallback? onTap;
  final ImageProvider? logo;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final style = MoaType.chipCount.copyWith(color: c.ink);
    // Figma hugs the name at whole pixels, and its DM Sans 12 runs about
    // half a pixel to a pixel wider than Skia's: the same width here, so a
    // strip of bubbles lands where Figma puts them.
    final painter = TextPainter(
      text: TextSpan(text: name, style: style),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = (painter.width + 0.5).ceilToDouble().clamp(56.0, 96.0);
    painter.dispose();
    return Semantics(
      button: true,
      label: name,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: width,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            MoaClubAvatar(name: name, logo: logo, ring: ring),
            const SizedBox(height: MoaSpace.s6),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
          ]),
        ),
      ),
    );
  }
}

/// A club to follow (Figma H3 "suggestions" row): logo, name, a line about
/// it, and a small ink Follow button.
class MoaFollowRow extends StatelessWidget {
  const MoaFollowRow({
    super.key,
    required this.name,
    required this.subtitle,
    required this.onOpen,
    required this.onFollow,
    this.logo,
    this.following = false,
    this.divider = false,
  });

  final String name;
  final String subtitle;
  final VoidCallback? onOpen;
  final VoidCallback? onFollow;
  final ImageProvider? logo;
  final bool following;

  /// A line under the row (all rows but the last).
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return GestureDetector(
      onTap: onOpen,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(MoaSpace.s12),
        decoration: divider ? BoxDecoration(border: Border(bottom: BorderSide(color: c.line))) : null,
        child: Row(children: [
          ClipOval(
            child: Container(
              width: 40,
              height: 40,
              color: c.sunken,
              child: logo == null ? null : Image(image: logo!, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: MoaSpace.s12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(name,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.bodyStrong.copyWith(color: c.ink)),
              const SizedBox(height: MoaSpace.s2),
              Text(subtitle,
                  maxLines: 2, overflow: TextOverflow.ellipsis, style: MoaType.postByline.copyWith(color: c.muted)),
            ]),
          ),
          const SizedBox(width: MoaSpace.s12),
          SizedBox(
            width: 96,
            child: MoaButton(
              label: following ? 'Following' : 'Follow',
              onPressed: onFollow,
              variant: following ? MoaButtonVariant.ghost : MoaButtonVariant.ink,
              size: MoaButtonSize.sm,
              expand: true,
            ),
          ),
        ]),
      ),
    );
  }
}
