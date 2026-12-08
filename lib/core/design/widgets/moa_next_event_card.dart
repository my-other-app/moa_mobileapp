import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_button.dart';
import 'moa_icon.dart';

/// Figma "Next Event Card" (434:2088): Home's hero for the next event you are
/// registered for. Ink surface, 20 radius; poster 72x90, when / title / venue,
/// a meta line, then "View ticket" + "Directions".
class MoaNextEventCard extends StatelessWidget {
  const MoaNextEventCard({
    super.key,
    required this.poster,
    required this.when,
    required this.title,
    required this.venue,
    required this.meta,
    required this.onViewTicket,
    this.onDirections,
    this.primaryLabel = 'View ticket',
    this.directionsLabel = 'Directions',
  });

  /// Null draws the sunken placeholder.
  final ImageProvider? poster;

  /// Drawn upper-case.
  final String when;
  final String title;
  final String venue;

  /// "Starts in 2 h", "Your ticket works offline".
  final String meta;
  final VoidCallback? onViewTicket;
  final VoidCallback? onDirections;
  final String primaryLabel;
  final String directionsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    return Container(
      padding: const EdgeInsets.all(MoaSpace.s16),
      decoration: BoxDecoration(
        color: c.inkSurface,
        borderRadius: BorderRadius.circular(MoaRadius.xl3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 72,
                height: 90,
                color: c.sunken,
                child: poster == null
                    ? null
                    : Image(image: poster!, fit: BoxFit.cover, filterQuality: FilterQuality.medium),
              ),
              const SizedBox(width: MoaSpace.s14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(when.toUpperCase(), style: MoaType.cardKicker.copyWith(color: c.textOnSecondaryMuted)),
                    const SizedBox(height: MoaSpace.s4),
                    Text(title, style: MoaType.cardTitle.copyWith(color: c.textOnSecondary)),
                    const SizedBox(height: MoaSpace.s4),
                    Text(venue, style: MoaType.bodyRelaxed.copyWith(color: c.textOnSecondaryMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: MoaSpace.s16),
          Row(
            children: [
              MoaIcon(MoaIcons.clock, size: 16, color: c.textOnSecondaryMuted),
              const SizedBox(width: MoaSpace.s8),
              Expanded(child: Text(meta, style: MoaType.bodyStrong.copyWith(color: c.textOnSecondary))),
            ],
          ),
          const SizedBox(height: MoaSpace.s16),
          Row(
            children: [
              Expanded(
                child: MoaButton(label: primaryLabel, onPressed: onViewTicket, expand: true),
              ),
              const SizedBox(width: MoaSpace.s8),
              GestureDetector(
                onTap: onDirections,
                child: SizedBox(
                  width: 120,
                  height: 44,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      MoaIcon(MoaIcons.navigation, size: 16, color: c.textOnSecondary),
                      const SizedBox(width: MoaSpace.s6),
                      Text(directionsLabel, style: MoaType.bodyStrong.copyWith(color: c.textOnSecondary)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
