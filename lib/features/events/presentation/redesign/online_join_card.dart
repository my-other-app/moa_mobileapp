// An online event's join link on the holder's ticket (backend batch 17:
// `online_join`, `GET /events/tickets/{code}/join`). The server gives the
// link only from 15 minutes before the start; before that the card says when.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/events/domain/online_join.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The card's words for [join]; null when there is nothing to say (not an
/// online event).
String? onlineJoinLine(OnlineJoin join) {
  if (!join.online) return null;
  final where = join.platform == null ? 'the online event' : join.platform!;
  return switch (join.status) {
    'open' => 'The link is live. Join on $where.',
    'not_yet' => join.opensAt == null
        ? 'The joining link shows here 15 minutes before the start.'
        : 'The joining link shows here at ${DateFormat('h:mm a').format(join.opensAt!)}, 15 minutes before the start.',
    'ended' => 'This online event has ended.',
    'no_link' => 'The organiser hasn’t added the joining link yet.',
    'unavailable' => 'This ticket can’t join the online event.',
    _ => null,
  };
}

class OnlineJoinCard extends StatelessWidget {
  const OnlineJoinCard({super.key, required this.join, required this.onJoin, this.buttonKey});

  final OnlineJoin join;
  final VoidCallback onJoin;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final line = onlineJoinLine(join);
    if (line == null) return const SizedBox.shrink();
    final c = context.moa;
    return Container(
      margin: const EdgeInsets.only(bottom: MoaSpace.s12),
      padding: const EdgeInsets.all(MoaSpace.s16),
      decoration: BoxDecoration(color: c.bg, borderRadius: BorderRadius.circular(MoaRadius.xl)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          MoaIcon(MoaIcons.video, size: 20, color: c.ink),
          const SizedBox(width: MoaSpace.s8),
          Expanded(child: Text(line, style: MoaType.bodyStrong.copyWith(color: c.ink))),
        ]),
        if (join.isOpen) ...[
          const SizedBox(height: MoaSpace.s12),
          MoaButton(
            key: buttonKey,
            label: join.platform == null ? 'Join now' : 'Join on ${join.platform}',
            icon: MoaIcons.externalLink,
            variant: MoaButtonVariant.ink,
            expand: true,
            onPressed: onJoin,
          ),
        ],
      ]),
    );
  }
}
