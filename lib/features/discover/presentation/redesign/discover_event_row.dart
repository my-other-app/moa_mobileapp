import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/discover/domain/entities/discover_event.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/discover/presentation/widgets/discover_format.dart';
import 'package:finnet/features/events/data/saved_events_repository.dart';
import 'package:finnet/shared/widgets/event_poster_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// A discover event as Figma's "Explore Event Row" (X1, X3, X6): poster,
/// club, title, "Tue 8 Dec · 16:00", place (or Online), price pill, and the
/// bookmark from [savedEventIdsProvider] (signed out: a tap asks to sign
/// in; a server without saved events: no bookmark).
class DiscoverEventRow extends ConsumerWidget {
  const DiscoverEventRow({super.key, required this.event});

  final DiscoverEvent event;

  static String? dateLine(DiscoverEvent e) =>
      e.startsAt == null ? null : DateFormat('EEE d MMM · HH:mm').format(e.startsAt!.toLocal());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = event;
    final saved = ref.watch(savedEventIdsProvider);
    final signedIn = ref.watch(isAuthenticatedProvider);
    return MoaEventRow(
      thumb: EventPosterImage(
          poster: e.poster, eventId: e.id, startsAt: e.startsAt, isOnline: e.isOnline, width: 88, height: 88),
      club: e.club?.name,
      title: e.name,
      date: dateLine(e),
      place: e.isOnline ? 'Online' : e.locationName,
      placeIcon: e.isOnline ? MoaIcons.video : MoaIcons.mapPin,
      price: cardPrice(e)?.toUpperCase(),
      saved: !saved.supported ? null : (saved.known[e.id] ?? false),
      onSave: () async {
        if (!signedIn) {
          startSignIn(context, ref);
          return;
        }
        final was = saved.known[e.id] ?? false;
        try {
          await ref.read(savedEventIdsProvider.notifier).toggle(e.id);
          ref.invalidate(eventSavedProvider(e.id));
        } catch (_) {
          if (!context.mounted) return;
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(content: Text(was ? "Couldn't unsave it. Try again." : "Couldn't save it. Try again.")));
        }
      },
      onTap: () => openDiscoverEvent(context, e.id),
    );
  }
}

/// Asks for the saved marks of [events] after this frame.
void askSavedMarks(WidgetRef ref, Iterable<DiscoverEvent> events) {
  final ids = [for (final e in events) e.id];
  if (ids.isEmpty) return;
  Future.microtask(() => ref.read(savedEventIdsProvider.notifier).ensure(ids));
}
