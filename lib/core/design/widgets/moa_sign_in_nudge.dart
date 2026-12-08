import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// The yellow "sign in" nudge a guest sees on Home (Figma H5 "nudge",
/// 478:18820): ticket icon, a Bebas title and one line of why. The whole
/// card opens sign-in.
class MoaSignInNudge extends StatelessWidget {
  const MoaSignInNudge({
    super.key,
    this.title = 'REGISTER IN TWO TAPS',
    this.body = 'Sign in to save events, get offline tickets and certificates.',
    required this.onTap,
  });

  final String title;
  final String body;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Semantics(
      button: true,
      label: '$title. $body',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: MoaSpace.s12),
          decoration: BoxDecoration(
            color: c.accent,
            border: Border.all(color: c.inkSurface),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Row(children: [
            MoaIcon(MoaIcons.ticket, size: 22, color: c.onAccent),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  height: 20,
                  child: Text(title, style: MoaType.buttonMd.copyWith(color: c.onAccent)),
                ),
                const SizedBox(height: MoaSpace.s2),
                Text(body, style: MoaType.small.copyWith(height: 1.5, color: c.onAccent)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
