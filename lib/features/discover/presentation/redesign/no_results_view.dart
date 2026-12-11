// Find events with nothing to show (Figma X5 "No results — relax filters",
// 522:20917 / dark 522:21118): the illustration on a white card, NOTHING
// MATCHES YET, what was asked for in a sentence, one row per filter that can
// be widened (with how many events that finds), NOTIFY ME WHEN ONE IS POSTED,
// then a few close matches.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_empty.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:flutter/material.dart';

/// One way to widen the search ("Any price · 2 events ›").
class NoResultsRelax {
  const NoResultsRelax({required this.label, required this.onTap, this.count, this.key});

  final String label;

  /// "2 events"; null while it is being counted.
  final String? count;
  final VoidCallback onTap;
  final Key? key;
}

/// X5's 345x46 relax row: ink outline, refresh icon, label, count, chevron.
class NoResultsRelaxRow extends StatelessWidget {
  const NoResultsRelaxRow({super.key, required this.relax});

  final NoResultsRelax relax;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final count = relax.count;
    return Semantics(
      button: true,
      label: count == null ? relax.label : '${relax.label}, $count',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: relax.onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            border: Border.all(color: c.ink),
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Row(children: [
            MoaIcon(MoaIcons.refresh, size: 16, color: c.ink),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: Text(relax.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: MoaType.labelStrong.copyWith(color: c.ink)),
            ),
            if (count != null) ...[
              const SizedBox(width: MoaSpace.s12),
              Text(count, style: MoaType.postByline.copyWith(color: c.muted)),
            ],
            const SizedBox(width: MoaSpace.s12),
            MoaIcon(MoaIcons.chevronRight, size: 16, color: c.muted),
          ]),
        ),
      ),
    );
  }
}

/// The empty block: illustration, title, the sentence, relax rows, notify.
class NoResultsBlock extends StatelessWidget {
  const NoResultsBlock({
    super.key,
    required this.body,
    required this.relaxes,
    required this.onNotify,
    this.title = 'NOTHING MATCHES YET',
    this.notifyLabel = 'NOTIFY ME WHEN ONE IS POSTED',
    this.notifyKey,
  });

  final String title;
  final String body;
  final List<NoResultsRelax> relaxes;
  final VoidCallback? onNotify;
  final String notifyLabel;
  final Key? notifyKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Padding(
      padding: const EdgeInsets.all(MoaSpace.s8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(MoaRadius.xl),
            child: ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: Image.asset(moaEmptyIllustration, width: 220, height: 220, fit: BoxFit.cover),
            ),
          ),
        ),
        const SizedBox(height: MoaSpace.s12),
        Semantics(
          header: true,
          child: Text(title, textAlign: TextAlign.center, style: MoaType.sectionTitle.copyWith(color: c.ink)),
        ),
        const SizedBox(height: MoaSpace.s12),
        Text(body, textAlign: TextAlign.center, style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
        if (relaxes.isNotEmpty) ...[
          const SizedBox(height: MoaSpace.s12),
          for (var i = 0; i < relaxes.length; i++) ...[
            if (i > 0) const SizedBox(height: MoaSpace.s8),
            NoResultsRelaxRow(key: relaxes[i].key, relax: relaxes[i]),
          ],
        ],
        const SizedBox(height: MoaSpace.s12),
        MoaButton(
          key: notifyKey,
          label: notifyLabel,
          icon: MoaIcons.bell,
          variant: MoaButtonVariant.ghost,
          expand: true,
          onPressed: onNotify,
        ),
      ]),
    );
  }
}

/// A list's small label ("MEANWHILE, CLOSE MATCHES", X2's "TOP EVENTS"):
/// DM Sans 12 bold, muted, 16 tall.
class DiscoverKicker extends StatelessWidget {
  const DiscoverKicker(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return SizedBox(
      height: 16,
      child: Semantics(
        header: true,
        child: Text(label, style: MoaType.cardKicker.copyWith(color: c.muted, height: 16 / 12)),
      ),
    );
  }
}
