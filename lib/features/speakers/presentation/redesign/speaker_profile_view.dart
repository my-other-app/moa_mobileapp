// Speaker profile (Figma E14 540:23256, dark 540:23423): photo, name, role
// and city, Follow, stats, About with topics, Speaking at, Past talks.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

class SpeakerEventLine {
  const SpeakerEventLine({
    this.key,
    required this.thumb,
    this.club,
    required this.title,
    this.date,
    this.place,
    this.price,
    this.onTap,
    this.saved,
    this.onSave,
  });

  final Key? key;
  final bool? saved;
  final VoidCallback? onSave;
  final Widget thumb;
  final String? club;
  final String title;
  final String? date;
  final String? place;
  final String? price;
  final VoidCallback? onTap;
}

class SpeakerTalkLine {
  const SpeakerTalkLine({required this.title, this.subtitle, this.onTap, this.key});

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Key? key;
}

class SpeakerProfileView extends StatelessWidget {
  const SpeakerProfileView({
    super.key,
    required this.name,
    required this.initials,
    this.photo,
    this.subtitle,
    required this.following,
    required this.onFollow,
    this.followKey,
    this.secondLabel,
    this.onSecond,
    this.stats = const [],
    this.bio,
    this.topics = const [],
    this.upcoming = const [],
    this.upcomingKey,
    this.past = const [],
    this.pastKey,
    this.extra = const [],
    this.empty,
    this.physics,
  });

  final String name;
  final String initials;
  final ImageProvider? photo;
  final String? subtitle;
  final bool following;
  final VoidCallback? onFollow;
  final Key? followKey;

  /// The ghost button beside Follow (Figma's "Message"); null hides it.
  final String? secondLabel;
  final VoidCallback? onSecond;
  final List<(String, String, String)> stats;
  final String? bio;
  final List<String> topics;
  final List<SpeakerEventLine> upcoming;
  final Key? upcomingKey;
  final List<SpeakerTalkLine> past;
  final Key? pastKey;

  /// Under About (the speaker's links).
  final List<Widget> extra;

  /// Said when there are no talks at all.
  final String? empty;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final children = <Widget>[
      Column(children: [
        Container(
          width: 96,
          height: 96,
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.sunken, shape: BoxShape.circle, border: Border.all(color: c.line)),
          child: photo == null
              ? Text(initials, style: MoaType.cardTitle.copyWith(color: c.ink))
              : Image(
                  image: photo!,
                  width: 96,
                  height: 96,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Text(initials, style: MoaType.cardTitle.copyWith(color: c.ink)),
                ),
        ),
        const SizedBox(height: MoaSpace.s10),
        Text(name, textAlign: TextAlign.center, style: MoaType.displayL.copyWith(color: c.ink)),
        if (subtitle != null) ...[
          const SizedBox(height: MoaSpace.s10),
          Text(subtitle!,
              textAlign: TextAlign.center, style: MoaType.fieldValue.copyWith(color: c.muted, height: 23 / 15)),
        ],
        const SizedBox(height: MoaSpace.s10),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          MoaButton(
            key: followKey,
            label: following ? 'Following' : 'Follow',
            icon: following ? MoaIcons.check : MoaIcons.plus,
            size: MoaButtonSize.sm,
            variant: following ? MoaButtonVariant.ghost : MoaButtonVariant.ink,
            onPressed: onFollow,
          ),
          if (secondLabel != null) ...[
            const SizedBox(width: MoaSpace.s8),
            MoaButton(label: secondLabel!, size: MoaButtonSize.sm, variant: MoaButtonVariant.ghost, onPressed: onSecond),
          ],
        ]),
      ]),
      if (stats.isNotEmpty) MoaStatRow(stats: stats),
      if (bio != null || topics.isNotEmpty || extra.isNotEmpty)
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const MoaPlainSectionHead(title: 'About'),
          if (bio != null) ...[
            const SizedBox(height: MoaSpace.s10),
            SelectableText(bio!, style: MoaType.fieldValue.copyWith(color: c.ink, height: 23 / 15)),
          ],
          if (topics.isNotEmpty) ...[
            const SizedBox(height: MoaSpace.s10),
            Wrap(spacing: 6, runSpacing: 6, children: [for (final t in topics) MoaTag(t, large: true)]),
          ],
          for (final w in extra) ...[const SizedBox(height: MoaSpace.s10), w],
        ]),
      if (upcoming.isNotEmpty)
        Column(key: upcomingKey, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const MoaPlainSectionHead(title: 'Speaking at'),
          for (final e in upcoming) ...[
            const SizedBox(height: MoaSpace.s10),
            MoaEventRow(
              key: e.key,
              thumb: e.thumb,
              club: e.club,
              title: e.title,
              date: e.date,
              place: e.place,
              price: e.price,
              onTap: e.onTap,
              saved: e.saved,
              onSave: e.onSave,
            ),
          ],
        ]),
      if (past.isNotEmpty)
        Column(key: pastKey, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const MoaPlainSectionHead(title: 'Past talks'),
          for (final t in past) MoaTalkRow(key: t.key, title: t.title, subtitle: t.subtitle, onTap: t.onTap),
        ]),
      if (upcoming.isEmpty && past.isEmpty && empty != null)
        Text(empty!, textAlign: TextAlign.center, style: MoaType.body.copyWith(color: c.muted, height: 1.5)),
    ];
    return ListView(
      physics: physics ?? const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, 50),
      children: [
        for (final (i, w) in children.indexed) ...[if (i > 0) const SizedBox(height: MoaSpace.s20), w],
      ],
    );
  }
}
