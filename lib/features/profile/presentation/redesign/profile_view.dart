// Profile (Figma P1 563:29510, dark 563:29680): the picture and name, the
// interests, three tiles (Events / Certificates / Badges), the lime "See how
// others see your profile" banner, then the menu rows (Door mode, on ink,
// only on a day they volunteer at the door). Plain data in, so goldens draw
// it with Figma's copy.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// One interest tag: its emoji and name.
typedef ProfileTag = ({String emoji, String label});

/// The head: a 76 round picture on lime, the name in Bebas 36, the college
/// line under it.
class ProfileHead extends StatelessWidget {
  const ProfileHead({super.key, required this.picture, required this.name, this.line});

  final Widget picture;
  final String name;
  final String? line;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Padding(
      padding: const EdgeInsets.only(top: MoaSpace.s8),
      child: Row(children: [
        Container(
          width: 76,
          height: 76,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
          child: picture,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Semantics(
              header: true,
              child: Text(name, maxLines: 2, style: MoaType.displayL.copyWith(color: c.ink)),
            ),
            if (line != null && line!.isNotEmpty) ...[
              const SizedBox(height: MoaSpace.s4),
              Text(line!, style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// "See how others see your profile": lime, eye, chevron.
class ProfilePublicBanner extends StatelessWidget {
  const ProfilePublicBanner({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.md)),
          child: Row(children: [
            MoaIcon(MoaIcons.eye, size: 18, color: c.onAccent),
            const SizedBox(width: 10),
            Expanded(
              child: Text('See how others see your profile',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.bodyStrong.copyWith(color: c.onAccent)),
            ),
            const SizedBox(width: 10),
            MoaIcon(MoaIcons.chevronRight, size: 18, color: c.onAccent),
          ]),
        ),
      ),
    );
  }
}

/// A menu row: a 40 well with the icon, the title and an optional line,
/// a chevron (not on Log out), a rule under it (not on the last).
/// [door]: the ink Door mode row with a lime well.
class ProfileMenuRow extends StatelessWidget {
  const ProfileMenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.onTap,
    this.chevron = true,
    this.divider = true,
    this.door = false,
    this.trailing,
  });

  /// In place of the chevron (P4's switches).
  final Widget? trailing;

  final MoaIcons icon;
  final String title;
  final String? detail;
  final VoidCallback? onTap;
  final bool chevron;
  final bool divider;
  final bool door;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final fg = door ? c.onInk : c.ink;
    final texts = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(title,
          maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.labelStrong.copyWith(color: fg, height: 19 / 15)),
      if (detail != null && detail!.isNotEmpty) ...[
        const SizedBox(height: MoaSpace.s2),
        Text(detail!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MoaType.postByline.copyWith(color: door ? c.onInkMuted : c.muted, height: 20 / 13)),
      ],
    ]);
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: door ? const EdgeInsets.all(MoaSpace.s12) : const EdgeInsets.symmetric(vertical: MoaSpace.s12),
          decoration: door
              ? BoxDecoration(color: c.inkSurface, borderRadius: BorderRadius.circular(MoaRadius.md))
              : BoxDecoration(border: divider ? Border(bottom: BorderSide(color: c.line)) : null),
          child: Row(children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: door ? c.accent : c.subtle, borderRadius: BorderRadius.circular(MoaRadius.md)),
              child: MoaIcon(icon, size: 20, color: door ? c.onAccent : c.ink),
            ),
            const SizedBox(width: 14),
            Expanded(child: texts),
            if (trailing != null) ...[
              const SizedBox(width: 14),
              trailing!,
            ] else if (chevron) ...[
              const SizedBox(width: 14),
              MoaIcon(MoaIcons.chevronRight, size: 18, color: door ? c.onInk : c.muted),
            ],
          ]),
        ),
      ),
    );
  }
}

/// The whole page body (no status bar, no tab bar): [bottom] clears the
/// floating tab bar.
class ProfileView extends StatelessWidget {
  const ProfileView({
    super.key,
    required this.head,
    this.above = const [],
    this.tags = const [],
    required this.events,
    required this.certificates,
    required this.badges,
    this.onEvents,
    this.onCertificates,
    this.onBadges,
    this.onPublic,
    this.publicKey,
    required this.rows,
    this.bottom = 116,
    this.physics,
  });

  final Widget head;

  /// Notices between the head and the tags (private profile, handle).
  final List<Widget> above;
  final List<ProfileTag> tags;
  final String events;
  final String certificates;
  final String badges;
  final VoidCallback? onEvents;
  final VoidCallback? onCertificates;
  final VoidCallback? onBadges;
  final VoidCallback? onPublic;
  final Key? publicKey;
  final List<Widget> rows;
  final double bottom;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    Widget tile(String emoji, String label, String value, VoidCallback? onTap) =>
        Expanded(child: MoaInfoTile(emoji: emoji, label: label, value: value, onTap: onTap));
    final sections = <Widget>[
      head,
      ...above,
      if (tags.isNotEmpty)
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final t in tags) MoaTag(t.label, emoji: t.emoji, large: true),
        ]),
      Row(children: [
        tile('🎟️', 'Events', events, onEvents),
        const SizedBox(width: 9),
        tile('📜', 'Certificates', certificates, onCertificates),
        const SizedBox(width: 10),
        tile('🏅', 'Badges', badges, onBadges),
      ]),
      ProfilePublicBanner(key: publicKey, onTap: onPublic),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    ];
    return ColoredBox(
      color: c.bg,
      child: ListView(
        physics: physics,
        padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, bottom),
        children: [
          for (final (i, w) in sections.indexed) ...[if (i > 0) const SizedBox(height: MoaSpace.s16), w],
        ],
      ),
    );
  }
}

/// "College of Engineering Trivandrum · 3rd year": the college, the year
/// of study (either alone when the other is missing).
String? profileCollegeLine(String? college, int? year) {
  final parts = [
    if (college != null && college.trim().isNotEmpty) college.trim(),
    if (year != null && year > 0) '${ordinal(year)} year',
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

String ordinal(int n) {
  final teen = n % 100 >= 11 && n % 100 <= 13;
  final suffix = teen
      ? 'th'
      : switch (n % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$n$suffix';
}
