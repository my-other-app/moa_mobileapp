// Feedback form parts (Figma E15–E18 600:23347…): the intro card, the
// question progress, the 0–10 scale, choice cards, the switch card and the
// certificate art on the thank-you screen.
import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_icon.dart';

/// "4 quick questions about …": the club's logo (or initials) and two lines
/// on the subtle fill.
class MoaIntroCard extends StatelessWidget {
  const MoaIntroCard({super.key, required this.initials, this.logo, required this.title, this.body});

  final String initials;
  final ImageProvider? logo;
  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final initialsText = Text(initials, style: MoaType.bodyStrong.copyWith(color: c.onInk, height: 20 / 14));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.xl)),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: c.inkSurface, borderRadius: BorderRadius.circular(MoaRadius.md)),
          child: logo == null
              ? initialsText
              : Image(
                  image: logo!, width: 40, height: 40, fit: BoxFit.cover, errorBuilder: (_, __, ___) => initialsText),
        ),
        const SizedBox(width: MoaSpace.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
            if (body != null) ...[
              const SizedBox(height: MoaSpace.s2),
              Text(body!, style: MoaType.postByline.copyWith(color: c.muted)),
            ],
          ]),
        ),
      ]),
    );
  }
}

/// "QUESTION 1 OF 4 · club" over a 6 px track.
class MoaQuestionProgress extends StatelessWidget {
  const MoaQuestionProgress({super.key, required this.label, this.trailing, required this.value});

  final String label;
  final String? trailing;

  /// 0–1.
  final double value;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 20,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(), style: MoaType.cardKicker.copyWith(color: c.muted, height: 16 / 12)),
          const SizedBox(width: MoaSpace.s8),
          Expanded(
            child: trailing == null
                ? const SizedBox()
                : Text(trailing!,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: MoaType.postByline.copyWith(color: c.muted)),
          ),
        ]),
      ),
      const SizedBox(height: MoaSpace.s8),
      Container(
        height: 6,
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(999)),
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          child: Container(decoration: BoxDecoration(color: c.inkSurface, borderRadius: BorderRadius.circular(3))),
        ),
      ),
    ]);
  }
}

/// A 0–10 (or 1–5) scale: 52 px points, six to a row, the ends named under.
class MoaScaleGrid extends StatelessWidget {
  const MoaScaleGrid({
    super.key,
    this.min = 0,
    this.max = 10,
    this.picked,
    required this.onPick,
    this.lowLabel,
    this.highLabel,
    this.keyPrefix,
  });

  final int min;
  final int max;
  final int? picked;
  final ValueChanged<int> onPick;
  final String? lowLabel;
  final String? highLabel;

  /// Points get `ValueKey('<prefix>-<n>')`.
  final String? keyPrefix;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final points = [for (var n = min; n <= max; n++) n];
    final rows = <List<int>>[];
    for (var i = 0; i < points.length; i += 6) {
      rows.add(points.sublist(i, i + 6 > points.length ? points.length : i + 6));
    }
    Widget point(int n) {
      final on = n == picked;
      return Semantics(
        button: true,
        selected: on,
        label: '$n',
        child: GestureDetector(
          key: keyPrefix == null ? null : ValueKey('$keyPrefix-$n'),
          behavior: HitTestBehavior.opaque,
          onTap: () => onPick(n),
          child: Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? c.accent : c.bg,
              border: Border.all(color: c.ink, width: on ? 1.5 : 1),
              borderRadius: BorderRadius.circular(MoaRadius.md),
            ),
            child:
                ExcludeSemantics(child: Text('$n', style: MoaType.cardTitle.copyWith(color: on ? c.onAccent : c.ink))),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (i, row) in rows.indexed) ...[
        if (i > 0) const SizedBox(height: MoaSpace.s8),
        Row(children: [
          for (final (j, n) in row.indexed) ...[if (j > 0) const SizedBox(width: MoaSpace.s8), point(n)],
        ]),
      ],
      if (lowLabel != null || highLabel != null) ...[
        const SizedBox(height: MoaSpace.s20),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(lowLabel ?? '', style: MoaType.postByline.copyWith(color: c.muted)),
          Text(highLabel ?? '', style: MoaType.postByline.copyWith(color: c.muted)),
        ]),
      ],
    ]);
  }
}

/// One answer as a card: a check box ([multi]) or a radio, a title and an
/// optional line under it. Picked: the soft lime fill and a 1.5 ink border.
class MoaChoiceCard extends StatelessWidget {
  const MoaChoiceCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.selected,
    this.multi = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final bool multi;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final mark = multi
        ? Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.ink : c.bg,
              border: Border.all(color: c.ink, width: 1.5),
              borderRadius: BorderRadius.circular(6),
            ),
            child: selected ? MoaIcon(MoaIcons.check, size: 14, color: c.bg) : null,
          )
        : Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: c.bg,
              shape: BoxShape.circle,
              border: Border.all(color: c.ink, width: selected ? 6 : 1.5, strokeAlign: BorderSide.strokeAlignInside),
            ),
          );
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: !multi,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: MoaSpace.s12),
          decoration: BoxDecoration(
            color: selected ? c.bgPrimarySoft : null,
            border: Border.all(color: c.ink, width: selected ? 1.5 : 1),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Row(children: [
            mark,
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: MoaSpace.s2),
                  Text(subtitle!, style: MoaType.postByline.copyWith(color: c.muted)),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// The 48x28 switch: lime with an ink-surface knob on the right when on.
class MoaSwitch extends StatelessWidget {
  const MoaSwitch({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 48,
          height: 28,
          // Figma: 3 px inside the 1 px stroke at the ends (the knob fills
          // the height).
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? c.accent : c.sunken,
            border: Border.all(color: value ? c.ink : c.fieldLine),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(color: value ? c.inkSurface : c.fieldLine, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}

/// An outlined card with an icon, two lines and a [MoaSwitch] (E17 "Send
/// without my name").
class MoaSwitchCard extends StatelessWidget {
  const MoaSwitchCard({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    required this.value,
    this.onChanged,
  });

  final MoaIcons icon;
  final String title;
  final String? body;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(border: Border.all(color: c.ink), borderRadius: BorderRadius.circular(MoaRadius.xl)),
        child: Row(children: [
          MoaIcon(icon, size: 18, color: c.ink),
          const SizedBox(width: MoaSpace.s12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
              if (body != null) ...[
                const SizedBox(height: MoaSpace.s2),
                Text(body!, style: MoaType.postByline.copyWith(color: c.muted)),
              ],
            ]),
          ),
          const SizedBox(width: MoaSpace.s12),
          MoaSwitch(value: value, onChanged: onChanged),
        ]),
      ),
    );
  }
}

/// Figma's "Certificate Art" (240x170): a generic certificate with the
/// person's name, drawn in code (the club's own design opens from the
/// button under it).
class MoaCertificateArt extends StatelessWidget {
  const MoaCertificateArt({super.key, required this.name, this.event = '', this.kind = 'OF PARTICIPATION'});

  final String name;
  final String event;
  final String kind;

  static const _paper = Color(0xFFFFFBEF);
  static const _ink = Color(0xFF2C333D);
  static const _gold = Color(0xFFF2C94C);
  static const _red = Color(0xFFE86A4A);

  @override
  Widget build(BuildContext context) {
    Widget shape(int i) {
      final color = i.isEven ? _gold : _red;
      return switch (i % 3) {
        0 => Container(width: 18, height: 18, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        1 => CustomPaint(size: const Size(18, 18), painter: _Triangle(color)),
        _ => Container(width: 18, height: 18, color: color),
      };
    }

    const dm = TextStyle(fontFamily: MoaFonts.sans, color: _ink);
    return Container(
      width: 240,
      height: 170,
      color: _paper,
      child: Stack(children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: 34,
          child: ColoredBox(
            color: _ink,
            child: Column(children: [
              for (var i = 0; i < 6; i++)
                Padding(padding: const EdgeInsets.only(top: 8, left: 8, right: 8), child: shape(i)),
            ]),
          ),
        ),
        Positioned(
            left: 40,
            top: 8,
            width: 194,
            height: 154,
            child: DecoratedBox(decoration: BoxDecoration(border: Border.all(color: _gold)))),
        Positioned(
          left: 50,
          top: 18,
          width: 170,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('CERTIFICATE',
                style: TextStyle(fontFamily: 'BebasNeue', fontSize: 30, height: 1.2, letterSpacing: 0.6, color: _ink)),
            Text(kind,
                style: dm.copyWith(
                    fontSize: 6,
                    letterSpacing: 1.2,
                    color: const Color(0xFF906909),
                    fontVariations: const [FontVariation('wght', 500)]).opsz),
            const SizedBox(height: 12),
            Text('PRESENTED TO', style: dm.copyWith(fontSize: 5, letterSpacing: 0.75, color: const Color(0xFF6B7280)).opsz),
            const SizedBox(height: 2),
            Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: dm.copyWith(fontSize: 13, height: 1.3, fontVariations: const [FontVariation('wght', 500)]).opsz),
            const SizedBox(height: 2),
            Container(width: 110, height: 1, color: _gold),
            const SizedBox(height: 2),
            Text(event,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: dm.copyWith(fontSize: 6, color: const Color(0xFF4B5563)).opsz),
          ]),
        ),
        Positioned(left: 50, top: 146, child: Container(width: 46, height: 1, color: const Color(0xFF9CA3AF))),
        Positioned(
          left: 186,
          top: 112,
          child: Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: _gold, shape: BoxShape.circle),
            child:
                Container(width: 24, height: 24, decoration: const BoxDecoration(color: _ink, shape: BoxShape.circle)),
          ),
        ),
      ]),
    );
  }
}

class _Triangle extends CustomPainter {
  const _Triangle(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
        Path()
          ..moveTo(size.width / 2, 0)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close(),
        Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Triangle old) => old.color != color;
}

/// The switch in a settings row (Figma P4 "switch"): 48x28, a 1.5 ink edge
/// either way; on: lime with the ink-surface knob right, off: subtle with a
/// muted knob left; the 20 px knob 4 in.
class MoaRowSwitch extends StatelessWidget {
  const MoaRowSwitch({super.key, required this.value, this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      toggled: value,
      enabled: onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(2.5),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(
            color: value ? c.accent : c.subtle,
            border: Border.all(color: c.ink, width: 1.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(color: value ? c.inkSurface : c.muted, shape: BoxShape.circle),
          ),
        ),
      ),
    );
  }
}
