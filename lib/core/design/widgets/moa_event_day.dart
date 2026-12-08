import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_button.dart';

/// Figma "Live Banner" (H4): danger-soft wash, 16 radius; a live dot, "LIVE
/// NOW · EVENT", what is happening, and a small "Join live" button.
class MoaLiveBanner extends StatelessWidget {
  const MoaLiveBanner({
    super.key,
    required this.kicker,
    required this.text,
    required this.onJoin,
    this.joinLabel = 'Join live',
  });

  final String kicker;
  final String text;
  final VoidCallback? onJoin;
  final String joinLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Container(
      padding: const EdgeInsets.all(MoaSpace.s12),
      decoration: BoxDecoration(
        color: c.vfBadBg,
        border: Border.all(color: c.vfBadLine),
        borderRadius: BorderRadius.circular(MoaRadius.xl),
      ),
      child: Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: c.live, shape: BoxShape.circle)),
        const SizedBox(width: MoaSpace.s12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(kicker.toUpperCase(), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: MoaType.cardKicker.copyWith(color: c.textLive)),
            const SizedBox(height: MoaSpace.s2),
            Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: MoaType.bodyStrong.copyWith(color: c.ink)),
          ]),
        ),
        const SizedBox(width: MoaSpace.s12),
        MoaButton(label: joinLabel, onPressed: onJoin, size: MoaButtonSize.sm),
      ]),
    );
  }
}

/// One session in Figma's "Agenda Slot": time (mono), title, room; the one
/// on now has the highlight wash and a NOW pill.
class MoaAgendaSlotData {
  const MoaAgendaSlotData({required this.time, required this.title, required this.room, this.now = false});
  final String time;
  final String title;
  final String room;
  final bool now;
}

/// Figma "agenda" (H4 "Next on stage"): the slots in an ink-bordered card,
/// ruled apart.
class MoaAgendaCard extends StatelessWidget {
  const MoaAgendaCard({super.key, required this.slots, this.onTap});

  final List<MoaAgendaSlotData> slots;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(border: Border.all(color: c.ink), borderRadius: BorderRadius.circular(MoaRadius.md)),
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final s in slots) _slot(context, s),
        ]),
      ),
    );
  }

  Widget _slot(BuildContext context, MoaAgendaSlotData s) {
    final c = context.moa;
    // Figma pads the slot on now 10 at the sides and the others 0 (as drawn);
    // every slot, the last too, has its rule, and Figma sets the text 13 down
    // and 11 up from it (its rule counts in the layout). The room line is 20.
    return Container(
      padding: EdgeInsets.fromLTRB(s.now ? MoaSpace.s10 : 0, 13, s.now ? MoaSpace.s10 : 0, 11),
      decoration: BoxDecoration(
        color: s.now ? c.bgPrimarySoft : null,
        border: Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 64, child: Text(s.time, style: MoaType.monoMedium.copyWith(color: c.text))),
        const SizedBox(width: MoaSpace.s16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(s.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: MoaType.bodyStrong.copyWith(color: c.ink)),
            const SizedBox(height: MoaSpace.s2),
            Text(s.room, maxLines: 1, overflow: TextOverflow.ellipsis, style: MoaType.postByline.copyWith(color: c.text, height: 20 / 13)),
          ]),
        ),
        if (s.now) ...[
          const SizedBox(width: MoaSpace.s16),
          Container(
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s10),
            decoration: BoxDecoration(
              color: c.accent,
              borderRadius: BorderRadius.circular(MoaRadius.full),
              boxShadow: context.moaShadows.pill,
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 7, height: 7, decoration: BoxDecoration(color: c.live, shape: BoxShape.circle)),
              const SizedBox(width: MoaSpace.s6),
              Text('NOW', style: MoaType.tabLabel.copyWith(color: c.onAccent)),
            ]),
          ),
        ],
      ]),
    );
  }
}
