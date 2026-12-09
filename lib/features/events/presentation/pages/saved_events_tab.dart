import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/features/events/data/saved_events_repository.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/event_poster_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Tickets > Saved: the events the person bookmarked, newest first, as
/// E14's event rows with the bookmark on (tap it to unsave). Pages of
/// `GET /user/saved-events?after&limit` (backend batch 4 item 6, waits on
/// deploy); a server without the route says so.
class SavedEventsTab extends ConsumerStatefulWidget {
  const SavedEventsTab({super.key});

  static const emptyKey = ValueKey('saved-empty');

  @override
  ConsumerState<SavedEventsTab> createState() => _SavedEventsTabState();
}

class _SavedEventsTabState extends ConsumerState<SavedEventsTab> {
  final List<SavedEvent> _items = [];
  String? _next;
  bool _loading = true;
  bool _loadingMore = false;
  bool _unsupported = false;
  String? _error;

  SavedEventsRepository get _repo => ref.read(savedEventsRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _first();
  }

  Future<void> _first() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await _repo.page();
      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(page.items);
        _next = page.next;
        _loading = false;
      });
    } on SavedEventsUnsupported {
      if (mounted) {
        setState(() {
          _unsupported = true;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = extractErrorMessage(e, defaultMessage: "Couldn't load your saved events.");
        });
      }
    }
  }

  Future<void> _more() async {
    final after = _next;
    if (after == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _repo.page(after: after);
      if (!mounted) return;
      setState(() {
        final have = {for (final e in _items) e.id};
        _items.addAll(page.items.where((e) => !have.contains(e.id)));
        _next = page.next;
      });
    } catch (_) {
      // The next scroll asks again.
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _unsave(SavedEvent event) async {
    final at = _items.indexOf(event);
    if (at < 0) return;
    setState(() => _items.removeAt(at));
    final ok = await _repo.unsave(event.id).catchError((_) => false);
    ref.invalidate(eventSavedProvider(event.id));
    if (!ok && mounted) {
      setState(() => _items.insert(at.clamp(0, _items.length), event));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Couldn't unsave. Try again.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    if (_loading) return const Center(child: AppSpinner());
    final note = _unsupported
        ? 'Saving events comes with the next update.'
        : _error ?? (_items.isEmpty ? 'Nothing saved yet. Tap the bookmark on an event to keep it here.' : null);
    if (note != null) {
      return AppRefresh(
        onRefresh: _first,
        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(32), children: [
          Column(key: SavedEventsTab.emptyKey, children: [
            MoaIcon(MoaIcons.bookmark, size: 32, color: c.muted),
            const SizedBox(height: MoaSpace.s12),
            Text(note, textAlign: TextAlign.center, style: MoaType.bodyRelaxed.copyWith(color: c.muted)),
          ]),
        ]),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.extentAfter < 400) _more();
        return false;
      },
      child: AppRefresh(
        onRefresh: _first,
        child: ListView.builder(
          primary: true,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 0, MoaSpace.s16, 116),
          itemCount: _items.length + (_next != null ? 1 : 0),
          itemBuilder: (context, i) {
            if (i == _items.length) {
              return const Padding(padding: EdgeInsets.all(16), child: Center(child: AppSpinner()));
            }
            final e = _items[i];
            final route = '/events/${e.slug ?? e.id}';
            return Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : MoaSpace.s4),
              child: MoaEventRow(
                key: ValueKey('saved-row-${e.id}'),
                thumb: EventPosterImage(
                    poster: e.poster, eventId: e.id, startsAt: e.startsAt, isOnline: e.isOnline, width: 88, height: 88),
                club: e.clubName,
                title: e.name,
                date: e.startsAt == null ? null : DateFormat('EEE d MMM · h:mm a').format(e.startsAt!.toLocal()),
                place: e.isOnline ? 'Online' : e.locationName,
                placeIcon: e.isOnline ? MoaIcons.video : MoaIcons.mapPin,
                price: e.hasFee ? null : 'Free',
                saved: true,
                onSave: () => _unsave(e),
                onTap: () => context.push(route),
              ),
            );
          },
        ),
      ),
    );
  }
}
