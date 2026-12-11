import 'dart:ui' show ImageFilter;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// Pieces of the event page (Figma E1, 531:21705).

// Figma's two-line rows are 41 tall: a 19 px title over a 20 px line.
TextStyle _rowTitle(BuildContext context) => MoaType.labelStrong.copyWith(height: 19 / 15, color: context.moa.ink);
TextStyle _rowMeta(BuildContext context) => MoaType.postByline.copyWith(height: 20 / 13, color: context.moa.muted);

/// A small grey tag under the poster ("Beginners welcome").
/// [text] in [style] without the letter spacing after its last letter:
/// Figma leaves it out of a line's width, Skia counts it, so a Bebas title
/// that just fits in Figma (E1A's 380 px) would wrap.
TextSpan moaSpacedSpan(String text, TextStyle style) {
  final chars = text.characters;
  if (chars.length < 2 || (style.letterSpacing ?? 0) == 0) return TextSpan(text: text, style: style);
  return TextSpan(style: style, children: [
    TextSpan(text: chars.skipLast(1).toString()),
    TextSpan(text: chars.last, style: const TextStyle(letterSpacing: 0)),
  ]);
}

class MoaTag extends StatelessWidget {
  const MoaTag(this.label, {super.key, this.large = false, this.emoji});

  final String label;

  /// Drawn before [label] in a box one font size wide (Figma's emoji
  /// advance), so the tag is as wide on every phone whatever its emoji font
  /// draws (flutter_test has none).
  final String? emoji;

  /// 13/140 in a 26 tall box (E14's topics) instead of 12/130 in 24.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final style = (large ? MoaType.small : MoaType.caption).copyWith(
        fontWeight: FontWeight.w600,
        fontVariations: const [FontVariation('wght', 600)],
        height: 1.3, // large: Figma 13/140 sits where Skia draws 13/130 in its 18 box
        color: c.ink).opsz;
    // The tags hug their text and sit in a row: Figma rounds each width up to
    // a whole px (with DM Sans at opsz = size the widths match Figma's).
    final lead = emoji == null || emoji!.isEmpty ? null : style.fontSize!;
    final text = lead == null ? label : ' $label';
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = (painter.width + (lead ?? 0)).ceilToDouble();
    painter.dispose();
    final words = Text(text, maxLines: 1, softWrap: false, style: style);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s8, vertical: MoaSpace.s4),
      decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(4)),
      child: SizedBox(
          width: width,
          height: large ? 18 : 16,
          child: lead == null
              ? words
              : Row(children: [
                  SizedBox(
                    width: lead,
                    child: OverflowBox(
                      maxWidth: double.infinity,
                      child: Text(emoji!, maxLines: 1, softWrap: false, style: style),
                    ),
                  ),
                  Expanded(child: words),
                ])),
    );
  }
}

/// The organiser row: a rounded-square logo (or initials), the club's name,
/// one line under it and an ink FOLLOW button.
class MoaOrgRow extends StatelessWidget {
  const MoaOrgRow({
    super.key,
    required this.name,
    required this.meta,
    this.logo,
    this.onOpen,
    this.followLabel,
    this.onFollow,
  });

  final String name;
  final String meta;
  final ImageProvider? logo;
  final VoidCallback? onOpen;

  /// "Follow" / "Following"; null hides the button.
  final String? followLabel;
  final VoidCallback? onFollow;

  static String initials(String name) {
    // Titles ("Dr.", "Prof.") are not initials: Figma's "Dr. Anjali Menon" is AM.
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty && !w.endsWith('.')).toList();
    if (words.isEmpty) return '';
    if (words.length == 1) return words.first.characters.take(2).toString().toUpperCase();
    return (words[0].characters.first + words[1].characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Row(children: [
      Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onOpen,
          child: Row(children: [
            // Figma: a club's own logo art is 44 (E2), initials sit in a 40
            // well (E1).
            Container(
              width: logo == null ? 40 : 44,
              height: logo == null ? 40 : 44,
              alignment: Alignment.center,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: c.sunken,
                border: logo == null ? Border.all(color: c.line) : null,
                borderRadius: BorderRadius.circular(10),
              ),
              child: logo == null
                  ? Text(initials(name), style: MoaType.bodyStrong.copyWith(color: c.ink))
                  : Image(image: logo!, fit: BoxFit.cover, width: 44, height: 44),
            ),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _rowTitle(context)),
                const SizedBox(height: MoaSpace.s2),
                Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: _rowMeta(context)),
              ]),
            ),
          ]),
        ),
      ),
      if (followLabel != null) ...[
        const SizedBox(width: MoaSpace.s12),
        MoaButton(
          key: const ValueKey('event-follow'),
          label: followLabel!,
          variant: MoaButtonVariant.ink,
          size: MoaButtonSize.sm,
          onPressed: onFollow,
        ),
      ],
    ]);
  }
}

/// "Event Info Tile": an emoji well, a label and a Bebas value.
class MoaInfoTile extends StatelessWidget {
  const MoaInfoTile({super.key, required this.emoji, required this.label, required this.value, this.onTap, this.tapLabel});

  /// What a tap does, for screen readers ("Add to calendar").
  final String? tapLabel;
  final String emoji;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final tile = Container(
      padding: const EdgeInsets.all(MoaSpace.s12),
      decoration: BoxDecoration(
        color: c.bg,
        border: Border.all(color: c.ink),
        borderRadius: BorderRadius.circular(MoaRadius.xl),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.md)),
          child: Text(emoji, style: MoaType.lede.copyWith(color: c.ink)),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 20,
          child: Text(label,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.postByline.copyWith(color: c.muted)),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 27,
          child: Text(value,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.cardTitle.copyWith(color: c.ink)),
        ),
      ]),
    );
    if (onTap == null) return tile;
    final tappable = GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: tile);
    if (tapLabel == null) return tappable;
    return Semantics(button: true, label: tapLabel, child: tappable);
  }
}

/// The facts grid: two tiles a row, 12 apart.
class MoaInfoGrid extends StatelessWidget {
  const MoaInfoGrid({super.key, required this.tiles, this.gap = MoaSpace.s12});

  final List<Widget> tiles;

  /// Between tiles both ways (T9: 9).
  final double gap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
      rows.add(Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: tiles[i]),
        SizedBox(width: gap),
        Expanded(child: i + 1 < tiles.length ? tiles[i + 1] : const SizedBox.shrink()),
      ]));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

/// A section head without the side gutter (the event page is padded
/// already): Bebas 30 title and an optional "Label ›" action.
class MoaPlainSectionHead extends StatelessWidget {
  const MoaPlainSectionHead({super.key, required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return SizedBox(
      height: 30,
      child: Row(children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.sectionTitle.copyWith(color: c.ink)),
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: MoaSpace.s8),
          Semantics(
            button: true,
            label: action,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAction,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!, style: MoaType.labelStrong.copyWith(color: c.ink)),
                const SizedBox(width: MoaSpace.s2),
                MoaIcon(MoaIcons.chevronRight, size: 18, color: c.ink),
              ]),
            ),
          ),
        ],
      ]),
    );
  }
}

/// One agenda slot: a mono time and the session (title + where), ruled
/// under.
class MoaAgendaSlot extends StatelessWidget {
  const MoaAgendaSlot({super.key, required this.time, required this.title, this.place});

  final String time;
  final String title;
  final String? place;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: MoaSpace.s12),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 39,
          child: Text(time, maxLines: 1, style: MoaType.monoMedium.copyWith(height: 18 / 13, color: c.muted)),
        ),
        const SizedBox(width: MoaSpace.s16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: _rowTitle(context)),
            if (place != null && place!.isNotEmpty) ...[
              const SizedBox(height: MoaSpace.s2),
              Text(place!, style: _rowMeta(context)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// A speaker card: round avatar (initials when no photo), name, role.
class MoaSpeakerCard extends StatelessWidget {
  const MoaSpeakerCard({super.key, required this.name, this.role, this.photo, this.onTap, this.grow = true});

  final String name;
  final String? role;
  final ImageProvider? photo;
  final VoidCallback? onTap;

  /// Q9b (owner, 9 Dec): the card grows to fit a long role. `false` keeps
  /// Figma's fixed 156 with the role running past the foot, as drawn (the
  /// goldens use Figma's copy and compare against the drawing).
  final bool grow;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final content = Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: c.sunken,
          shape: BoxShape.circle,
          border: photo == null ? Border.all(color: c.line) : null,
        ),
        child: photo == null
            ? Text(MoaOrgRow.initials(name), style: MoaType.cardTitle.copyWith(color: c.ink))
            : Image(image: photo!, fit: BoxFit.cover, width: 56, height: 56),
      ),
      const SizedBox(height: 6),
      Text(name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: MoaType.bodyStrong.copyWith(height: 20 / 14, color: c.ink)),
      const SizedBox(height: 6),
      if (role != null)
        Text(role!,
            maxLines: grow ? 3 : 2,
            overflow: grow ? TextOverflow.ellipsis : TextOverflow.visible,
            textAlign: TextAlign.center,
            style: MoaType.postByline.copyWith(color: c.muted)),
    ]);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 112,
        height: grow ? null : 156,
        // Q9b (owner, 9 Dec): the card grows to fit a long role; 156 as drawn.
        constraints: const BoxConstraints(minHeight: 156),
        padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s8, vertical: MoaSpace.s12),
        decoration: BoxDecoration(border: Border.all(color: c.ink), borderRadius: BorderRadius.circular(MoaRadius.xl)),
        child: grow ? content : OverflowBox(alignment: Alignment.topCenter, maxHeight: double.infinity, child: content),
      ),
    );
  }
}

/// The venue card: a yellow map-pin well, the place and a line under it.
class MoaVenueCard extends StatelessWidget {
  const MoaVenueCard({super.key, required this.name, this.detail, this.icon = MoaIcons.mapPin, this.onTap});

  final String name;
  final String? detail;
  final MoaIcons icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(MoaSpace.s16),
        decoration: BoxDecoration(border: Border.all(color: c.ink), borderRadius: BorderRadius.circular(MoaRadius.xl)),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.md)),
            child: MoaIcon(icon, size: 20, color: c.onAccent),
          ),
          const SizedBox(width: MoaSpace.s12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: _rowTitle(context)),
              if (detail != null && detail!.isNotEmpty) ...[
                const SizedBox(height: MoaSpace.s2),
                Text(detail!, maxLines: 2, overflow: TextOverflow.ellipsis, style: _rowMeta(context)),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

/// A "Need help?" row: icon, title + line, chevron.
class MoaHelpRow extends StatelessWidget {
  const MoaHelpRow({super.key, required this.icon, required this.title, required this.subtitle, this.onTap});

  final MoaIcons icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: title,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: MoaSpace.s12),
          child: Row(children: [
            MoaIcon(icon, size: 20, color: c.muted),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: _rowTitle(context)),
                const SizedBox(height: MoaSpace.s2),
                Text(subtitle, style: _rowMeta(context)),
              ]),
            ),
            const SizedBox(width: MoaSpace.s12),
            MoaIcon(MoaIcons.chevronRight, size: 18, color: c.muted),
          ]),
        ),
      ),
    );
  }
}

/// The event page's sticky foot (Figma "sticky action"): an optional red
/// deadline strip, then the price and the main button. Frosted, ruled on top.
class MoaEventActionBar extends StatelessWidget {
  const MoaEventActionBar({
    super.key,
    this.deadline,
    this.deadlineTrailing,
    this.price,
    this.priceNote,
    this.label,
    this.onPressed,
    this.icon,
    this.bottomInset,
    this.deadlineLabel,
    this.above = const [],
    this.below = const [],
    this.buttonKey = const ValueKey('event-action'),
    this.deadlineMuted = false,
  });

  final String? deadline;

  /// A grey strip (E12 "This event has ended") instead of the red one.
  final bool deadlineMuted;

  /// Replaces [deadline]'s text (a ticking countdown).
  final Widget? deadlineLabel;

  /// Notes over the bar's row (a review note, waiting-list places, seats).
  final List<Widget> above;

  /// Under the button (a second action).
  final List<Widget> below;
  final Key buttonKey;
  final String? deadlineTrailing;

  /// Price and button; a bar with neither shows only [above] (an iPhone's
  /// note for an event it doesn't sell).
  final String? price;
  final String? priceNote;
  final String? label;
  final VoidCallback? onPressed;

  /// The button's leading icon (E2's external link on "Pay on web").
  final MoaIcons? icon;

  /// Space under the button (the home indicator); defaults to the view's.
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bottom = (bottomInset ?? MediaQuery.viewPaddingOf(context).bottom) + MoaSpace.s12;
    return DecoratedBox(
      decoration: const BoxDecoration(
        boxShadow: [BoxShadow(color: Color(0x14000000), offset: Offset(0, -4), blurRadius: 16)],
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16, bottom),
            decoration: BoxDecoration(
              color: c.bg.withValues(alpha: 0.9),
              border: Border(top: BorderSide(color: c.line)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final w in above) ...[w, const SizedBox(height: MoaSpace.s10)],
              if (deadline != null || deadlineLabel != null) ...[
                Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s12),
                  decoration: BoxDecoration(
                      color: deadlineMuted ? c.subtle : c.vfBadBg, borderRadius: BorderRadius.circular(MoaRadius.md)),
                  child: Row(children: [
                    MoaIcon(MoaIcons.clock, size: 16, color: deadlineMuted ? c.muted : c.vfBadInk),
                    const SizedBox(width: MoaSpace.s8),
                    Expanded(
                      child: DefaultTextStyle(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: MoaType.small.copyWith(
                            fontWeight: FontWeight.w600,
                            fontVariations: const [FontVariation('wght', 600)],
                            height: 1.4,
                            color: deadlineMuted ? c.muted : c.vfBadInk).opsz,
                        child: deadlineLabel ?? Text(deadline!),
                      ),
                    ),
                    if (deadlineTrailing != null) ...[
                      const SizedBox(width: MoaSpace.s8),
                      Text(deadlineTrailing!,
                          style: MoaType.postByline.copyWith(color: deadlineMuted ? c.muted : c.vfBadInk)),
                    ],
                  ]),
                ),
                const SizedBox(height: MoaSpace.s10),
              ],
              if (label != null) Row(children: [
                if (price != null) ...[
                Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                      height: 27, child: Text(price!, style: MoaType.cardTitle.copyWith(color: c.ink))),
                  if (priceNote != null)
                    SizedBox(height: 20, child: Text(priceNote!, style: MoaType.postByline.copyWith(color: c.muted))),
                ]),
                const SizedBox(width: MoaSpace.s12),
                ],
                Expanded(
                  child: MoaButton(
                    key: buttonKey,
                    label: label!,
                    icon: icon,
                    variant: MoaButtonVariant.ink,
                    expand: true,
                    onPressed: onPressed,
                  ),
                ),
              ]),
              ...below,
            ]),
          ),
        ),
      ),
    );
  }
}

/// E10 "How the waitlist works": a 1 px ink box, a users-icon heading and
/// check lines in muted text.
class MoaWaitlistCard extends StatelessWidget {
  const MoaWaitlistCard({super.key, this.title = 'How the waitlist works', required this.points});

  final String title;
  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Container(
      padding: const EdgeInsets.all(MoaSpace.s16),
      decoration: BoxDecoration(
        border: Border.all(color: c.ink),
        borderRadius: BorderRadius.circular(MoaRadius.xl),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          MoaIcon(MoaIcons.users, size: 18, color: c.ink),
          const SizedBox(width: MoaSpace.s8),
          Expanded(child: Text(title, style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15))),
        ]),
        for (final p in points) ...[
          const SizedBox(height: MoaSpace.s10),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            MoaIcon(MoaIcons.check, size: 16, color: c.muted),
            const SizedBox(width: MoaSpace.s8),
            Expanded(child: Text(p, style: MoaType.body.copyWith(color: c.muted, height: 1.5))),
          ]),
        ],
      ]),
    );
  }
}

/// E12 "You were there!": a lime box with a check, a line under it and the
/// certificate row (or a note on it).
class MoaAttendedCard extends StatelessWidget {
  const MoaAttendedCard({
    super.key,
    this.title = 'You were there!',
    this.subtitle,
    this.certificateTitle,
    this.certificateNote,
    this.certificateNoteKey,
    this.onCertificate,
    this.certificateKey,
  });

  final String title;
  final String? subtitle;

  /// The certificate row; null hides it.
  final String? certificateTitle;
  final String? certificateNote;
  final Key? certificateNoteKey;

  /// Opens it; null: a note only (still to come, or taken back).
  final VoidCallback? onCertificate;
  final Key? certificateKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final row = certificateTitle == null
        ? null
        : Container(
            padding: const EdgeInsets.all(MoaSpace.s12),
            decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(MoaRadius.md)),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.sm)),
                child: MoaIcon(MoaIcons.award, size: 22, color: c.ink),
              ),
              const SizedBox(width: MoaSpace.s12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(certificateTitle!, style: MoaType.bodyStrong.copyWith(color: c.ink)),
                  if (certificateNote != null) ...[
                    const SizedBox(height: 2),
                    Text(certificateNote!,
                        key: certificateNoteKey, style: MoaType.postByline.copyWith(color: c.muted)),
                  ],
                ]),
              ),
              if (onCertificate != null) ...[
                const SizedBox(width: MoaSpace.s12),
                MoaIcon(MoaIcons.download, size: 20, color: c.ink),
              ],
            ]),
          );
    return Container(
      padding: const EdgeInsets.all(MoaSpace.s16),
      decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.xl)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.inkSurface, shape: BoxShape.circle),
            child: MoaIcon(MoaIcons.check, size: 18, color: c.onInk),
          ),
          const SizedBox(width: MoaSpace.s10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: MoaType.labelStrong.copyWith(
                      color: c.onAccent,
                      height: 19 / 15,
                      fontWeight: FontWeight.w700,
                      fontVariations: const [FontVariation('wght', 700)]).opsz),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: MoaType.postByline.copyWith(color: c.onAccent)),
              ],
            ]),
          ),
        ]),
        if (row != null) ...[
          const SizedBox(height: 14),
          onCertificate == null
              ? row
              : Semantics(
                  button: true,
                  child: GestureDetector(
                      key: certificateKey, behavior: HitTestBehavior.opaque, onTap: onCertificate, child: row),
                ),
        ],
      ]),
    );
  }
}

/// E12 "Recap": up to three stat tiles in a row and a winner line.
class MoaRecapSection extends StatelessWidget {
  const MoaRecapSection({super.key, this.stats = const [], this.winner, this.action, this.onAction});

  /// (emoji, label, value)
  final List<(String, String, String)> stats;
  final String? winner;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      MoaPlainSectionHead(title: 'Recap', action: action, onAction: onAction),
      if (stats.isNotEmpty) ...[
        const SizedBox(height: MoaSpace.s12),
        MoaStatRow(stats: stats),
      ],
      if (winner != null) ...[
        const SizedBox(height: MoaSpace.s12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s14, vertical: MoaSpace.s12),
          decoration: BoxDecoration(
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.xl),
          ),
          child: Row(children: [
            MoaIcon(MoaIcons.trophy, size: 20, color: c.ink),
            const SizedBox(width: MoaSpace.s10),
            Expanded(child: Text(winner!, style: MoaType.body.copyWith(color: c.ink, height: 1.5))),
          ]),
        ),
      ],
    ]);
  }
}

/// Up to three stat tiles in a row (E12 recap, E14 speaker): 114 + 9 + 114
/// + 10 + 114 as Figma lays them on 361.
class MoaStatRow extends StatelessWidget {
  const MoaStatRow({super.key, required this.stats});

  /// (emoji, label, value)
  final List<(String, String, String)> stats;

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < 3; i++) ...[
        if (i > 0) SizedBox(width: i == 1 ? 9 : 10),
        Expanded(
          child: i < stats.length
              ? MoaInfoTile(emoji: stats[i].$1, label: stats[i].$2, value: stats[i].$3)
              : const SizedBox.shrink(),
        ),
      ],
    ]);
  }
}

/// Figma "Explore Event Row": an 88 poster, the club, the title, date and
/// place lines, a price pill, and a bookmark.
class MoaEventRow extends StatelessWidget {
  const MoaEventRow({
    super.key,
    required this.thumb,
    this.club,
    required this.title,
    this.date,
    this.place,
    this.price,
    this.saved,
    this.onSave,
    this.onTap,
    this.placeIcon = MoaIcons.mapPin,
    this.trailing,
  });

  final Widget thumb;
  final String? club;
  final String title;
  final String? date;
  final String? place;
  final String? price;

  /// Figma swaps the pin for a video icon on online events.
  final MoaIcons placeIcon;

  /// In the bookmark's place when there is no bookmark (T1's QR).
  final Widget? trailing;

  /// Null hides the bookmark (signed out, or a server without saving).
  final bool? saved;
  final VoidCallback? onSave;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final meta = MoaType.postByline.copyWith(color: c.muted);
    Widget line(MoaIcons icon, String text) => Row(children: [
          MoaIcon(icon, size: 14, color: c.muted),
          const SizedBox(width: 6),
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: meta)),
        ]);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(MoaRadius.md),
          child: SizedBox(width: 88, height: 88, child: thumb),
        ),
        const SizedBox(width: MoaSpace.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (club != null) ...[
              Text(club!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MoaType.small.copyWith(
                      fontWeight: FontWeight.w600,
                      fontVariations: const [FontVariation('wght', 600)],
                      height: 1.4,
                      color: c.muted).opsz),
              const SizedBox(height: 4),
            ],
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
            if (date != null) ...[const SizedBox(height: 4), line(MoaIcons.calendar, date!)],
            if (place != null) ...[const SizedBox(height: 4), line(placeIcon, place!)],
            if (price != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s8, vertical: 2),
                decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(4)),
                child: Text(price!,
                    // A fallback glyph ("Rate it ★") keeps the pill's 16 px line.
                    strutStyle: const StrutStyle(fontSize: 12, height: 1.3, forceStrutHeight: true),
                    style: MoaType.caption.copyWith(
                        fontWeight: FontWeight.w600,
                        fontVariations: const [FontVariation('wght', 600)],
                        height: 1.3,
                        color: c.onAccent).opsz),
              ),
            ],
          ]),
        ),
        if (saved == null && trailing != null) ...[
          const SizedBox(width: MoaSpace.s12),
          Padding(padding: const EdgeInsets.only(top: 2), child: trailing),
        ],
        if (saved != null) ...[
          const SizedBox(width: MoaSpace.s12),
          Semantics(
            button: true,
            label: saved! ? 'Saved' : 'Save',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSave,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: MoaIcon(MoaIcons.bookmark, size: 20, color: saved! ? c.ink : c.muted, filled: saved!),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}

/// A talk line (E14 "Past talks"): a mic well, title and where/when, a
/// chevron; a hairline under it.
class MoaTalkRow extends StatelessWidget {
  const MoaTalkRow({super.key, required this.title, this.subtitle, this.onTap});

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: MoaSpace.s12),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.sm)),
            child: MoaIcon(MoaIcons.mic, size: 18, color: c.ink),
          ),
          const SizedBox(width: MoaSpace.s12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.postByline.copyWith(color: c.muted)),
              ],
            ]),
          ),
          const SizedBox(width: MoaSpace.s12),
          MoaIcon(MoaIcons.chevronRight, size: 18, color: c.muted),
        ]),
      ),
    );
  }
}

/// Figma X8 club row (the clubs directory): the club's 44 round logo, or
/// its initials in a 40 rounded well; the name over one line ("Startups ·
/// 212 followers"); an ink FOLLOW, or a ghost FOLLOWING once they follow.
/// 10 px above and below; the row is as tall as its tallest part.
class MoaClubRow extends StatelessWidget {
  const MoaClubRow({
    super.key,
    required this.name,
    required this.meta,
    this.logo,
    this.following = false,
    this.onOpen,
    this.onFollow,
    this.followKey,
    this.vertical = MoaSpace.s10,
  });

  final String name;
  final String meta;
  final ImageProvider? logo;
  final bool following;

  /// Space above and below (X8 10; X2's typeahead 0).
  final double vertical;
  final VoidCallback? onOpen;

  /// Null hides the button (the person's own club, say).
  final VoidCallback? onFollow;
  final Key? followKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final mark = logo == null
        ? Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.sunken,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(MoaOrgRow.initials(name), style: MoaType.bodyStrong.copyWith(color: c.ink)),
          )
        : Container(
            width: 44,
            height: 44,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: c.sunken, shape: BoxShape.circle),
            child: Image(image: logo!, fit: BoxFit.cover, width: 44, height: 44),
          );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onOpen,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: vertical),
        child: Row(children: [
          mark,
          const SizedBox(width: MoaSpace.s12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: _rowTitle(context)),
              const SizedBox(height: MoaSpace.s2),
              Text(meta, maxLines: 1, overflow: TextOverflow.ellipsis, style: _rowMeta(context)),
            ]),
          ),
          if (onFollow != null) ...[
            const SizedBox(width: MoaSpace.s12),
            MoaButton(
              key: followKey,
              label: following ? 'Following' : 'Follow',
              variant: following ? MoaButtonVariant.ghost : MoaButtonVariant.ink,
              size: MoaButtonSize.sm,
              onPressed: onFollow,
            ),
          ],
        ]),
      ),
    );
  }
}

/// A labelled group of rows (X8 "AT CET · 9 CLUBS"): the label, then the
/// rows with a 1 px rule between them, 4 px apart.
class MoaRowGroup extends StatelessWidget {
  const MoaRowGroup({super.key, this.label, required this.rows});

  final String? label;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final children = <Widget>[
      if (label != null) Text(label!, style: MoaType.cardKicker.copyWith(color: c.muted)),
      for (var i = 0; i < rows.length; i++) ...[
        if (i > 0) Container(height: 1, color: c.line),
        rows[i],
      ],
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) const SizedBox(height: MoaSpace.s4),
        children[i],
      ],
    ]);
  }
}
