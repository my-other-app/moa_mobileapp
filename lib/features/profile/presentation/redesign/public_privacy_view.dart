// Public profile & privacy (Figma P4 563:30150, dark 563:30285): HOW OTHERS
// SEE YOU (a card as a stranger sees them), WHAT'S VISIBLE (switches), and
// the note that phone and email never show.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_feedback.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/profile/presentation/redesign/profile_view.dart';
import 'package:flutter/material.dart';

/// One switch row.
typedef PrivacySwitch = ({
  MoaIcons icon,
  String title,
  String? detail,
  bool value,
  ValueChanged<bool>? onChanged,
  Key? key,
});

const _shadow = [BoxShadow(color: Color(0x14000000), offset: Offset(0, 8), blurRadius: 24)];

class PublicPrivacyView extends StatelessWidget {
  const PublicPrivacyView({
    super.key,
    required this.picture,
    required this.name,
    this.college,
    this.badges = const [],
    this.eventsShown = false,
    this.onCard,
    this.cardKey,
    required this.switches,
    this.onBack,
    this.onQr,
    this.qrKey,
    this.bottom = 50,
  });

  final Widget picture;
  final String name;

  /// Null: hidden (or none).
  final String? college;

  /// Up to four earned badges' emoji, when badges show.
  final List<String> badges;
  final bool eventsShown;

  /// The card opens the full public-profile editor.
  final VoidCallback? onCard;
  final Key? cardKey;
  final List<PrivacySwitch> switches;
  final VoidCallback? onBack;

  /// My QR, in the bar (not in Figma: approved, P1's My QR moved here).
  final VoidCallback? onQr;
  final Key? qrKey;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final kicker = MoaType.cardKicker.copyWith(color: c.muted);
    final small = MoaType.postByline.copyWith(color: c.muted, height: 20 / 13);
    final card = Semantics(
      button: onCard != null,
      label: onCard == null ? null : 'Edit your public profile',
      child: GestureDetector(
        key: cardKey,
        behavior: HitTestBehavior.opaque,
        onTap: onCard,
        child: Container(
          padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 20, MoaSpace.s16, MoaSpace.s16),
          decoration: BoxDecoration(
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.xl),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64,
              height: 64,
              clipBehavior: Clip.antiAlias,
              // Figma's card has no fill, so its drop shadow falls from
              // what is in it: the picture and the badge wells.
              decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle, boxShadow: _shadow),
              child: picture,
            ),
            const SizedBox(height: MoaSpace.s12),
            Text(name, textAlign: TextAlign.center, style: MoaType.sectionTitle.copyWith(color: c.ink)),
            if (college != null) ...[
              const SizedBox(height: MoaSpace.s12),
              Text(college!, textAlign: TextAlign.center, style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
            ],
            if (badges.isNotEmpty) ...[
              const SizedBox(height: MoaSpace.s12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final (i, b) in badges.take(4).indexed) ...[
                  if (i > 0) const SizedBox(width: MoaSpace.s8),
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.md), boxShadow: _shadow),
                    child: Text(b, style: MoaType.labelStrong.copyWith(fontWeight: FontWeight.w400, height: 1.5)),
                  ),
                ],
              ]),
            ],
            const SizedBox(height: MoaSpace.s12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              MoaIcon(eventsShown ? MoaIcons.eye : MoaIcons.eyeOff, size: 14, color: c.muted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(eventsShown ? 'Events attended are visible' : 'Events attended are hidden',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
              ),
            ]),
          ]),
        ),
      ),
    );
    final rows = [
      for (final (i, s) in switches.indexed)
        ProfileMenuRow(
          key: s.key,
          icon: s.icon,
          title: s.title,
          detail: s.detail,
          divider: i < switches.length - 1,
          onTap: s.onChanged == null ? null : () => s.onChanged!(!s.value),
          trailing: MoaRowSwitch(value: s.value, onChanged: s.onChanged),
        ),
    ];
    final sections = <Widget>[
      Text('HOW OTHERS SEE YOU', style: kicker),
      card,
      Text('WHAT’S VISIBLE', style: kicker),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        MoaIcon(MoaIcons.lock, size: 14, color: c.muted),
        const SizedBox(width: MoaSpace.s8),
        Expanded(child: Text('Your phone number and email are never shown on your public profile.', style: small)),
      ]),
    ];
    return ColoredBox(
      color: c.bg,
      child: Column(children: [
        MoaAppBar(
          title: 'Public profile',
          onBack: onBack,
          balanced: false,
          action: onQr == null ? null : MoaIcons.qrCode,
          onAction: onQr,
          actionLabel: 'My QR',
          actionKey: qrKey,
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, bottom),
            children: [
              for (final (i, w) in sections.indexed) ...[if (i > 0) const SizedBox(height: MoaSpace.s16), w],
            ],
          ),
        ),
      ]),
    );
  }
}
