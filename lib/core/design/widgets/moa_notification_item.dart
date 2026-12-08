import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_icon.dart';

/// Figma "Notification Item": a 40 px icon tile, title, one or two lines of
/// detail, when; an unread one has the highlight wash and a dot.
class MoaNotificationItem extends StatelessWidget {
  const MoaNotificationItem({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.when,
    required this.onTap,
    this.unread = false,
  });

  final MoaIcons icon;
  final String title;
  final String detail;
  final String when;
  final VoidCallback? onTap;
  final bool unread;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: [if (unread) 'Unread', title, detail, when].join('. '),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          color: unread ? c.bgPrimarySoft : null,
          padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s16, vertical: MoaSpace.s14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.sunken, borderRadius: BorderRadius.circular(MoaRadius.lg)),
              child: MoaIcon(icon, size: 20, color: c.ink),
            ),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: MoaType.bodyStrong.copyWith(color: c.ink)),
                const SizedBox(height: MoaSpace.s2),
                if (detail.isNotEmpty) ...[
                  Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
                  const SizedBox(height: MoaSpace.s2),
                ],
                Text(when, maxLines: 1, style: MoaType.chipCount.copyWith(color: c.muted)),
              ]),
            ),
            const SizedBox(width: MoaSpace.s12),
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: unread ? c.badge : null, shape: BoxShape.circle),
            ),
          ]),
        ),
      ),
    );
  }
}

/// A list's section label ("TODAY") with an optional link at the right
/// ("Mark all as read").
class MoaListSectionHead extends StatelessWidget {
  const MoaListSectionHead({super.key, required this.label, this.top = MoaSpace.s4, this.link, this.onLink});

  final String label;
  final double top;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Padding(
      padding: EdgeInsets.fromLTRB(MoaSpace.s16, top, MoaSpace.s16, MoaSpace.s4),
      child: SizedBox(
        height: link == null ? 16 : 20,
        child: Row(children: [
          Expanded(child: Text(label.toUpperCase(), style: MoaType.cardKicker.copyWith(color: c.muted))),
          if (link != null)
            Semantics(
              button: true,
              child: GestureDetector(
                onTap: onLink,
                child: Text(link!,
                    style: MoaType.bodyStrong.copyWith(
                        color: c.ink, decoration: TextDecoration.underline, decorationColor: c.ink)),
              ),
            ),
        ]),
      ),
    );
  }
}
