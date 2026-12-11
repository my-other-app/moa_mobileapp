// Edit interests (Figma P3 563:29945, dark 563:30106): WHAT ARE YOU INTO?,
// the lede, a group of chips per topic (lime with a check when picked), and
// a sticky foot with "N selected" + a line, and SAVE.
import 'dart:ui' show ImageFilter;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:flutter/material.dart';

/// One interest chip.
typedef InterestChoice = ({String emoji, String label, bool selected, VoidCallback? onTap, Key? key});

/// A topic's chips under its name.
typedef InterestGroup = ({String title, List<InterestChoice> choices});

/// The most interests a person keeps, and the fewest P3 asks for.
const interestsMost = 5;
const interestsFewest = 3;

class EditInterestsView extends StatelessWidget {
  const EditInterestsView({
    super.key,
    required this.groups,
    required this.count,
    this.body,
    this.onSave,
    this.saving = false,
    this.saveKey,
    this.onBack,
  });

  final List<InterestGroup> groups;
  final int count;

  /// In place of the groups (loading, could not load).
  final Widget? body;
  final VoidCallback? onSave;
  final bool saving;
  final Key? saveKey;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final children = <Widget>[
      Semantics(header: true, child: Text('What are you into?', style: MoaType.displayL.copyWith(color: c.ink))),
      Text('We use these to pick events for “For you”. Choose at least $interestsFewest.',
          style: MoaType.bodyRelaxed.copyWith(fontSize: 15, height: 1.5, color: c.muted).opsz),
      if (body != null)
        body!
      else
        for (final g in groups)
          Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(g.title.toUpperCase(), style: MoaType.cardKicker.copyWith(color: c.muted)),
            const SizedBox(height: MoaSpace.s8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final ch in g.choices)
                MoaChip(key: ch.key, label: ch.label, emoji: ch.emoji, selected: ch.selected, onTap: ch.onTap),
            ]),
          ]),
    ];
    return ColoredBox(
      color: c.bg,
      child: Column(children: [
        MoaAppBar(title: 'Interests', onBack: onBack, balanced: false),
        Expanded(
          child: Stack(children: [
            ListView(
              padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, 119),
              children: [
                for (final (i, w) in children.indexed) ...[if (i > 0) const SizedBox(height: MoaSpace.s16), w],
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: InterestsFoot(count: count, onSave: onSave, saving: saving, saveKey: saveKey),
            ),
          ]),
        ),
      ]),
    );
  }
}

/// "5 selected / Nice mix" beside SAVE, frosted, ruled on top.
class InterestsFoot extends StatelessWidget {
  const InterestsFoot({super.key, required this.count, this.onSave, this.saving = false, this.saveKey});

  final int count;
  final VoidCallback? onSave;
  final bool saving;
  final Key? saveKey;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bottom = MediaQuery.viewPaddingOf(context).bottom + MoaSpace.s12;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s12, MoaSpace.s16, bottom),
          decoration: BoxDecoration(
            color: c.bg.withValues(alpha: 0.9),
            border: Border(top: BorderSide(color: c.line)),
          ),
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text('$count selected', style: MoaType.postTitle.copyWith(color: c.ink, height: 19 / 15)),
              Text(interestsCountLine(count), style: MoaType.postByline.copyWith(color: c.muted, height: 20 / 13)),
            ]),
            const SizedBox(width: MoaSpace.s12),
            Expanded(
              child: MoaButton(
                key: saveKey,
                label: saving ? 'SAVING…' : 'SAVE',
                variant: MoaButtonVariant.ink,
                expand: true,
                onPressed: saving || count < interestsFewest ? null : onSave,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Under "N selected": how far from the fewest, or how it looks.
String interestsCountLine(int n) {
  if (n < interestsFewest) return 'Pick ${interestsFewest - n} more';
  if (n >= interestsMost) return 'Nice mix';
  final left = interestsMost - n;
  return 'Room for $left more';
}
