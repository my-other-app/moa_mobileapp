import 'dart:ui' show ImageFilter;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// A 42 px frosted button over a picture (Figma X7 "glass button"): white
/// at 55% on a 16 px blur, a 70% white edge, a 20 px icon in a fixed ink
/// (the glass is light in both themes).
class MoaGlassButton extends StatelessWidget {
  const MoaGlassButton({super.key, required this.icon, required this.onTap, required this.semanticLabel});

  final MoaIcons icon;
  final VoidCallback? onTap;
  final String semanticLabel;

  static const _ink = Color(0xFF1F2430);

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: semanticLabel,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(MoaRadius.md),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.55),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
                  borderRadius: BorderRadius.circular(MoaRadius.md),
                ),
                child: MoaIcon(icon, size: 20, color: _ink),
              ),
            ),
          ),
        ),
      );
}

/// X7's hero: 320 tall under the status bar, the topic's wash with its art
/// fitted in, back and share as glass buttons 8 below its top.
class TopicHero extends StatelessWidget {
  const TopicHero({super.key, required this.tint, this.art, required this.onBack, this.onShare});

  final Color tint;
  final ImageProvider? art;
  final VoidCallback onBack;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 320,
        child: Stack(fit: StackFit.expand, children: [
          ColoredBox(color: tint),
          if (art != null) Image(image: art!, fit: BoxFit.contain),
          Positioned(
            left: MoaSpace.s16,
            top: MoaSpace.s8,
            child: MoaGlassButton(
                key: const ValueKey('topic-back'), icon: MoaIcons.arrowLeft, onTap: onBack, semanticLabel: 'Back'),
          ),
          if (onShare != null)
            Positioned(
              right: MoaSpace.s16,
              top: MoaSpace.s8,
              child: MoaGlassButton(
                  key: const ValueKey('topic-share'), icon: MoaIcons.share, onTap: onShare, semanticLabel: 'Share'),
            ),
        ]),
      );
}

/// One of X7's numbers: "18 upcoming".
typedef TopicStat = ({String value, String label});

/// X7's title block: TOPIC, the name (Bebas 60), what it covers, its
/// numbers and FOLLOW TOPIC.
class TopicTitleBlock extends StatelessWidget {
  const TopicTitleBlock({
    super.key,
    required this.name,
    this.description,
    this.stats = const [],
    required this.following,
    required this.onFollow,
    this.below,
  });

  final String name;
  final String? description;
  final List<TopicStat> stats;
  final bool following;
  final VoidCallback? onFollow;

  /// Under the button (a link's interest, picked).
  final Widget? below;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final children = <Widget>[
      Text('TOPIC', style: MoaType.cardKicker.copyWith(color: c.muted)),
      Semantics(
        header: true,
        child: Text(name,
            style: MoaType.displayL.copyWith(fontSize: 60, height: 57 / 60, letterSpacing: 0, color: c.ink)),
      ),
      if (description != null && description!.trim().isNotEmpty)
        Text(description!.trim(), style: MoaType.fieldValue.copyWith(color: c.muted)),
      if (stats.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: MoaSpace.s6),
          child: Wrap(spacing: MoaSpace.s16, children: [
            for (final s in stats)
              Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(s.value, style: MoaType.postTitle.copyWith(color: c.ink)),
                const SizedBox(width: MoaSpace.s4),
                Text(s.label, style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
              ]),
          ]),
        ),
      MoaButton(
        key: const ValueKey('topic-follow'),
        label: following ? 'Following topic' : 'Follow topic',
        icon: following ? MoaIcons.check : MoaIcons.plus,
        variant: following ? MoaButtonVariant.ghost : MoaButtonVariant.primary,
        expand: true,
        onPressed: onFollow,
      ),
      if (below != null) below!,
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: MoaSpace.s6),
        children[i],
      ],
    ]);
  }
}

/// X7's RELATED TOPICS: the label, then the topics as chips, wrapped.
class TopicRelated extends StatelessWidget {
  const TopicRelated({super.key, required this.topics});

  final List<({String key, String name, VoidCallback onTap})> topics;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text('RELATED TOPICS', style: MoaType.cardKicker.copyWith(color: c.muted)),
      const SizedBox(height: MoaSpace.s10),
      Wrap(spacing: MoaSpace.s8, runSpacing: MoaSpace.s8, children: [
        for (final t in topics) MoaChip(key: ValueKey(t.key), label: t.name, onTap: t.onTap),
      ]),
    ]);
  }
}
