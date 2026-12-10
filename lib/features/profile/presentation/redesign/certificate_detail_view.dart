// One certificate (Figma T9 548:25754, dark 548:25879): the render on a
// lime panel, the event, its ID to copy, the club, four facts, a line on
// checking it, and DOWNLOAD PDF / LINKEDIN under the status. Plain data in.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_result.dart';
import 'package:flutter/material.dart';

class CertificateDetailView extends StatelessWidget {
  const CertificateDetailView({
    super.key,
    required this.preview,
    required this.title,
    this.number,
    this.onCopyNumber,
    this.clubName,
    this.clubLogo,
    required this.issued,
    required this.type,
    required this.pinned,
    this.onPin,
    this.onVerify,
    this.status = 'Attended and certificate generated',
    required this.onDownload,
    this.onLinkedIn,
    this.onMore,
    this.bottomInset,
  });

  static const copyKey = ValueKey('certificate-copy-id');
  static const pinKey = ValueKey('certificate-pin');
  static const verifyKey = ValueKey('certificate-verify');
  static const downloadKey = ValueKey('certificate-download');
  static const linkedInKey = ValueKey('certificate-linkedin');
  static const moreKey = ValueKey('certificate-more');

  final Widget preview;
  final String title;

  /// What anyone checks it by ("MOA-CRT-8K21-0912"); null hides the line.
  final String? number;
  final VoidCallback? onCopyNumber;
  final String? clubName;
  final Widget? clubLogo;
  final String issued;
  final String type;
  final bool pinned;
  final VoidCallback? onPin;

  /// Null: nothing to check it by, so no line saying anyone can.
  final VoidCallback? onVerify;
  final String status;
  final VoidCallback onDownload;
  final VoidCallback? onLinkedIn;
  final VoidCallback? onMore;
  final double? bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final body = <Widget>[
      // The render on lime, 14 / 30 around it, with Figma's drop.
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
        decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.xl)),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [BoxShadow(color: Color(0x38000000), offset: Offset(0, 10), blurRadius: 24)],
          ),
          child: preview,
        ),
      ),
      Text(title, style: MoaType.displayL.copyWith(color: c.ink)),
      if (number != null)
        Semantics(
          button: onCopyNumber != null,
          label: 'Copy certificate ID $number',
          excludeSemantics: true,
          child: GestureDetector(
            key: copyKey,
            behavior: HitTestBehavior.opaque,
            onTap: onCopyNumber,
            child: SizedBox(
              height: 21,
              child: Row(children: [
                Text('Certificate ID', style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
                const SizedBox(width: MoaSpace.s6),
                Flexible(
                  child: Text(number!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: MoaType.monoMedium.copyWith(color: c.ink, height: 18 / 13)),
                ),
                const SizedBox(width: MoaSpace.s6),
                MoaIcon(MoaIcons.copy, size: 14, color: c.muted),
              ]),
            ),
          ),
        ),
      if (clubName != null)
        Row(children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.md)),
            child: clubLogo ?? Text(MoaOrgRow.initials(clubName!), style: MoaType.bodyStrong.copyWith(color: c.ink)),
          ),
          const SizedBox(width: MoaSpace.s10),
          Expanded(
            child: Text(clubName!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MoaType.labelStrong.copyWith(color: c.ink, height: 19 / 15)),
          ),
        ]),
      MoaInfoGrid(gap: 9, tiles: [
        MoaInfoTile(emoji: '📅', label: 'Issued', value: issued),
        MoaInfoTile(emoji: '🏆', label: 'Type', value: type),
        const MoaInfoTile(emoji: '✅', label: 'Verified', value: 'By the club'),
        MoaInfoTile(
          key: pinKey,
          emoji: '📌',
          label: 'Pinned',
          value: pinned ? 'On profile' : 'Not pinned',
          onTap: onPin,
          tapLabel: pinned ? 'Unpin from profile' : 'Pin to profile',
        ),
      ]),
      if (onVerify != null)
        Semantics(
          button: true,
          child: GestureDetector(
            key: verifyKey,
            behavior: HitTestBehavior.opaque,
            onTap: onVerify,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: MoaSpace.s12),
              decoration: BoxDecoration(color: c.subtle, borderRadius: BorderRadius.circular(MoaRadius.md)),
              child: Row(children: [
                MoaIcon(MoaIcons.shieldCheck, size: 18, color: c.ink),
                const SizedBox(width: MoaSpace.s10),
                Expanded(
                  child: Text(
                    'Anyone can check this at myotherapp.in/verify with the ID above.',
                    style: MoaType.bodyRelaxed.copyWith(color: c.ink),
                  ),
                ),
              ]),
            ),
          ),
        ),
    ];
    return ColoredBox(
      color: c.bg,
      child: Column(children: [
        MoaAppBar(title: 'Certificate', action: MoaIcons.moreHorizontal, actionLabel: 'More', actionKey: moreKey, onAction: onMore),
        Expanded(
          child: Stack(children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, 161),
              children: [
                for (final (i, w) in body.indexed) ...[if (i > 0) const SizedBox(height: MoaSpace.s16), w],
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: MoaStickyActions(
                bottomInset: bottomInset,
                solidInDark: true,
                above: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s10, vertical: 6),
                    decoration: BoxDecoration(color: c.accent, borderRadius: BorderRadius.circular(MoaRadius.sm)),
                    child: Row(children: [
                      MoaIcon(MoaIcons.check, size: 14, color: c.onAccent),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(status,
                            style: MoaType.small.copyWith(
                                fontWeight: FontWeight.w600,
                                fontVariations: const [FontVariation('wght', 600)],
                                height: 18 / 13,
                                color: c.onAccent).opsz),
                      ),
                    ]),
                  ),
                ],
                sideBySide: onLinkedIn != null,
                secondaryHug: true,
                primaryKey: downloadKey,
                primaryLabel: 'DOWNLOAD PDF',
                primaryIcon: MoaIcons.download,
                onPrimary: onDownload,
                secondaryKey: linkedInKey,
                secondaryLabel: onLinkedIn == null ? null : 'LINKEDIN',
                secondaryIcon: MoaIcons.share,
                onSecondary: onLinkedIn,
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}
