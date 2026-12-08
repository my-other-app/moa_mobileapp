import 'package:finnet/core/cache/api_cache.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_next_event_card.dart';
import 'package:finnet/features/events/domain/entities/saved_ticket.dart';
import 'package:finnet/core/design/widgets/moa_event_day.dart';
import 'package:finnet/features/events/presentation/providers/event_day_provider.dart';
import 'package:finnet/features/events/presentation/providers/saved_tickets_provider.dart';
import 'package:finnet/features/events/presentation/utils/event_feed.dart';
import 'package:finnet/features/events/presentation/utils/saved_feed.dart';
import 'package:finnet/features/home/presentation/redesign/home_for_you_view.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/shared/utils/image_url.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// Home › For you, redesigned (Figma H1): the next ticket on the phone, then
/// `/events/for-you` a page at a time (the same saved-first feed as before).
class ForYouFeedPage extends ConsumerStatefulWidget {
  const ForYouFeedPage({super.key});

  @override
  ConsumerState<ForYouFeedPage> createState() => _ForYouFeedPageState();
}

class _ForYouFeedPageState extends ConsumerState<ForYouFeedPage>
    with AutomaticKeepAliveClientMixin, SavedFirstPageFeed<ForYouFeedPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  String feedPage(int offset) =>
      '/events/for-you?offset=$offset&limit=${SavedFirstPageFeed.pageSize}';

  @override
  CachePolicy get feedPolicy => CachePolicy.shared;

  @override
  String get feedErrorFallback => 'Could not load your feed.';

  @override
  void initState() {
    super.initState();
    fetchFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (isLoading) return const Center(child: AppSpinner());
    if (errorMessage != null) return ErrorView(message: errorMessage, onRetry: fetchFirstPage);

    final next = nextTicket(ref.watch(savedTicketsProvider), DateTime.now());
    final college = ref.watch(profileProvider).profile?.organization?.name;
    // Event day (Figma H4): the next ticket's event is today.
    final day = next != null && isEventDay(next.startsAt, DateTime.now());
    return NotificationListener<ScrollNotification>(
      onNotification: onFeedScroll,
      child: RefreshIndicator(
        onRefresh: fetchFirstPage,
        child: HomeForYouFeed(
          liveBanner: day ? _liveBanner(context, next) : null,
          agenda: day ? _agenda(next) : null,
          pickedLabel: college == null || college.isEmpty ? 'Picked for you' : 'Picked for you · near $college',
          nextEvent: next == null ? null : _nextCard(context, next),
          items: [
            for (final e in events)
              if (e is Map) _post(context, Map<String, dynamic>.from(e)),
          ],
          footer: hasMore ? const Center(child: AppSpinner()) : null,
        ),
      ),
    );
  }

  MoaNextEventCard _nextCard(BuildContext context, SavedTicket t) => MoaNextEventCard(
        poster: t.posterUrl == null ? null : NetworkImage(t.posterUrl!),
        when: nextEventWhen(t.startsAt, DateTime.now()),
        title: t.eventName,
        venue: t.isOnline ? 'Online' : (t.venue ?? ''),
        meta: 'Your ticket works offline',
        onViewTicket: () => context.push('/tickets/${t.code}'),
      );

  Widget? _liveBanner(BuildContext context, SavedTicket t) {
    final live = ref.watch(eventLiveBannerProvider(t.eventId)).valueOrNull;
    if (live == null || !live.isEventLive) return null;
    final text = live.bannerText ?? live.pollPrompt ?? live.quizTitle ?? 'The live room is open';
    return MoaLiveBanner(
      kicker: 'Live now · ${t.eventName}',
      text: text,
      onJoin: () => context.push('/events/${t.eventId}/live'),
    );
  }

  Widget? _agenda(SavedTicket t) {
    final agenda = ref.watch(eventAgendaProvider(t.eventId)).valueOrNull;
    if (agenda == null) return null;
    final slots = nextOnStage(agenda, DateTime.now());
    if (slots.isEmpty) return null;
    return MoaAgendaCard(
      onTap: () => context.push('/events/${t.eventId}'),
      slots: [
        for (final (i, now) in slots)
          MoaAgendaSlotData(
            time: DateFormat('HH:mm').format(i.startsAt.toLocal()),
            title: i.title,
            room: i.location ?? '',
            now: now,
          ),
      ],
    );
  }

  Widget _post(BuildContext context, Map<String, dynamic> event) {
    final club = event['club'] is Map ? Map<String, dynamic>.from(event['club'] as Map) : const <String, dynamic>{};
    final id = event['id'];
    final logo = imageUrlFrom(club['logo']);
    final poster = imageUrlFrom(event['poster']);
    void open() => context.push('/events/$id');
    return MoaEventPost(
      title: '${event['name'] ?? ''}',
      club: '${club['name'] ?? ''}',
      meta: eventCardTags(event).join('  ✷  '),
      logo: logo == null ? null : NetworkImage(logo),
      poster: poster == null ? null : NetworkImage(poster),
      onOpen: id == null ? null : open,
    );
  }
}

/// The soonest ticket that has not ended, not revoked.
SavedTicket? nextTicket(List<SavedTicket> tickets, DateTime now) {
  final upcoming = tickets
      .where((t) => !t.revoked && t.startsAt != null && t.startsAt!.isAfter(now.subtract(const Duration(hours: 12))))
      .toList()
    ..sort((a, b) => a.startsAt!.compareTo(b.startsAt!));
  return upcoming.isEmpty ? null : upcoming.first;
}

/// Whether [start] is today on the phone.
bool isEventDay(DateTime? start, DateTime now) {
  if (start == null) return false;
  final l = start.toLocal();
  return l.year == now.year && l.month == now.month && l.day == now.day;
}

/// "Sun 20 Dec · 09:00 · in 3 days" (drawn upper-case by the card).
String nextEventWhen(DateTime? start, DateTime now) {
  if (start == null) return '';
  final local = start.toLocal();
  final days = DateTime(local.year, local.month, local.day)
      .difference(DateTime(now.year, now.month, now.day))
      .inDays;
  final rel = days <= 0 ? 'today' : days == 1 ? 'tomorrow' : 'in $days days';
  return '${DateFormat('EEE d MMM · HH:mm').format(local)} · $rel';
}
