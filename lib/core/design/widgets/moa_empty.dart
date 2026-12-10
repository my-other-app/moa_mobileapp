// The app's empty state (Figma T2 "No tickets yet", T10 "No certificates
// yet"): the 200 px illustration, a Bebas title, a muted line, an ink
// button and an optional link under it; 12 apart, 8 in from the sides.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// Figma's "Empty-state illo src / No results" (1x, 2.0x, 3.0x).
const moaEmptyIllustration = 'assets/images/empty_no_results.png';

class MoaEmptyState extends StatelessWidget {
  const MoaEmptyState({
    super.key,
    required this.title,
    required this.body,
    this.illustration = moaEmptyIllustration,
    this.actionLabel,
    this.onAction,
    this.actionKey,
    this.linkLabel,
    this.linkIcon,
    this.onLink,
    this.linkKey,
  });

  final String title;
  final String body;
  final String illustration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;
  final String? linkLabel;
  final MoaIcons? linkIcon;
  final VoidCallback? onLink;
  final Key? linkKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Padding(
      padding: const EdgeInsets.fromLTRB(MoaSpace.s8, MoaSpace.s24, MoaSpace.s8, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(child: Image.asset(illustration, width: 200, height: 200)),
        const SizedBox(height: MoaSpace.s12),
        Text(title, textAlign: TextAlign.center, style: MoaType.sectionTitle.copyWith(color: c.ink)),
        const SizedBox(height: MoaSpace.s12),
        // Figma rounds the 15/1.5 line to 23.
        Text(body, textAlign: TextAlign.center, style: MoaType.fieldValue.copyWith(color: c.muted, height: 23 / 15)),
        if (actionLabel != null) ...[
          const SizedBox(height: MoaSpace.s12),
          MoaButton(key: actionKey, label: actionLabel!, variant: MoaButtonVariant.ink, expand: true, onPressed: onAction),
        ],
        if (linkLabel != null) ...[
          const SizedBox(height: MoaSpace.s12),
          Center(
            child: Semantics(
              button: true,
              child: GestureDetector(
                key: linkKey,
                behavior: HitTestBehavior.opaque,
                onTap: onLink,
                child: SizedBox(
                  height: 20,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (linkIcon != null) ...[
                      MoaIcon(linkIcon!, size: 16, color: c.ink),
                      const SizedBox(width: MoaSpace.s6),
                    ],
                    Text(linkLabel!, style: MoaType.bodyStrong.copyWith(color: c.ink)),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}
