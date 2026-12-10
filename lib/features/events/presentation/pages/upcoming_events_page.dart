import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/features/events/domain/registration_status.dart';
import 'package:finnet/features/events/domain/ticketing.dart';
import 'package:finnet/features/events/presentation/utils/event_feed.dart';
import 'package:finnet/features/events/presentation/utils/saved_feed.dart';
import 'package:finnet/shared/widgets/event_card.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/widgets/shimmer_widgets.dart';
import 'package:finnet/features/events/data/saved_events_repository.dart';
import 'package:finnet/features/events/presentation/pages/saved_ticket_page.dart';
import 'package:finnet/features/events/presentation/providers/event_cancellation_provider.dart';
import 'package:finnet/features/events/presentation/providers/registration_requests_provider.dart';
import 'package:finnet/features/events/presentation/providers/saved_tickets_provider.dart';
import 'package:finnet/features/events/presentation/widgets/approval/waiting_requests_section.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_rows.dart';
import 'package:finnet/features/events/presentation/redesign/tickets_view.dart';

class UpcomingEventsPage extends ConsumerStatefulWidget {
  const UpcomingEventsPage({super.key, this.onShowSaved});

  /// T2's "See N saved events": the Saved tab.
  final VoidCallback? onShowSaved;

  @override
  ConsumerState<UpcomingEventsPage> createState() =>
      _UpcomingEventsPageState();
}

class _UpcomingEventsPageState extends ConsumerState<UpcomingEventsPage>
    with AutomaticKeepAliveClientMixin, SavedFirstPageFeed<UpcomingEventsPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  String feedPage(int offset) =>
      '/events/list?is_registered=true&is_ended=false&offset=$offset&limit=${SavedFirstPageFeed.pageSize}';

  /// The person's own registrations, with their tickets: encrypted, and
  /// never pruned to make room.
  @override
  CachePolicy get feedPolicy => CachePolicy.personalKept;

  @override
  String get feedErrorFallback => 'Could not load upcoming events.';

  @override
  void initState() {
    super.initState();
    fetchFirstPage();
    // Registrations under review (or waiting for the payment):
    // the phone's copy at once, then the server's. A server without them
    // shows nothing.
    _requests.refresh();
  }

  MyRegistrationRequestsNotifier get _requests =>
      ref.read(myRegistrationRequestsProvider.notifier);

  /// Pull to refresh: the registrations and the requests together.
  Future<void> _refreshAll() =>
      Future.wait([fetchFirstPage(), _requests.refresh()]);

  /// The list came from the server: every ticket on it is saved for the
  /// door in the background -- its details, its QR, the club's design and
  /// its PDF -- so a registration made since the app started opens with no
  /// network too, not only those saved at start-up.
  @override
  void onFirstPage(List<dynamic> items, {required bool fresh}) {
    if (!fresh) return;
    // Back online, or pulled: the requests too (a confirmed one has become
    // a registration on this list).
    _requests.refreshIfOlderThan(const Duration(seconds: 30));
    if (items.isEmpty) return;
    ref
        .read(savedTicketsProvider.notifier)
        .refreshIfOlderThan(const Duration(seconds: 30));
  }

  /// Opens the event straight into paying; the list is fetched again after,
  /// so a paid registration comes back with its ticket.
  Future<void> _finishPayment(Map<String, dynamic> event) async {
    final id = event['id'];
    if (id is! num) return;
    await context.push('/events/${id.toInt()}',
        extra: {'status': finishPaymentStatus});
    if (mounted) await fetchFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final requests = ref.watch(myRegistrationRequestsProvider);
    final waiting = requests.open;
    // The club didn't confirm these: said, so they aren't left wondering.
    final declined = requests.notConfirmed();

    if (isLoading) {
      return const ColoredBox(
        color: Colors.transparent,
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            children: [
              ShimmerEventCard(),
              SizedBox(height: 32),
              ShimmerEventCard(),
              SizedBox(height: 32),
              ShimmerEventCard(),
            ],
          ),
        ),
      );
    }

    if (errorMessage != null) {
      // Nothing saved of the list and no network: the tickets saved on the
      // phone, if there are any, rather than an error.
      return Container(
        color: Colors.transparent,
        child: SavedTicketsFallback(
          fallback: ErrorView(
            message: errorMessage,
            onRetry: fetchFirstPage,
          ),
        ),
      );
    }

    if (events.isEmpty) {
      if (waiting.isEmpty && declined.isEmpty) {
        // T2: no tickets yet.
        return AppRefresh(
          onRefresh: _refreshAll,
          child: ListView(
            primary: true,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 0, MoaSpace.s16, 116),
            children: [
              TicketsEmptyView(
                savedCount: ref.watch(savedEventsCountProvider).valueOrNull,
                onExplore: () => context.go('/explore'),
                onSaved: widget.onShowSaved,
              ),
            ],
          ),
        );
      }
      // No tickets yet, but registrations under review (or not confirmed):
      // those.
      return Container(
        color: Colors.transparent,
        child: AppRefresh(
          onRefresh: _refreshAll,
          child: ListView(
            primary: true,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              WaitingRequestsSection(
                requests: waiting,
                declined: declined,
                onAnswersReturn: _requests.refresh,
              ),
            ],
          ),
        ),
      );
    }

    // T1: the requests (when there are any), the next ticket as a card,
    // "Later" and the rest as rows; a registration in any other state
    // (payment due, called off, details asked, taken back) keeps its card.
    final entries = <(double, Widget)>[];
    if (waiting.isNotEmpty || declined.isNotEmpty) {
      entries.add((
        0,
        WaitingRequestsSection(requests: waiting, declined: declined, onAnswersReturn: _requests.refresh),
      ));
    }
    var plain = 0;
    for (final raw in events) {
      final event = Map<String, dynamic>.from(raw as Map? ?? const <String, dynamic>{});
      final gap = entries.isEmpty ? 0.0 : MoaSpace.s16;
      if (isPlainTicket(event)) {
        // Still a card of its own should the event turn out called off.
        Widget card(Widget look) => _RegistrationCard(
            event: event, onFinishPayment: () => _finishPayment(event), onAnswersReturn: fetchFirstPage, plain: look);
        if (plain == 0) {
          entries.add((gap, card(TicketNextCard(event: event))));
        } else {
          if (plain == 1) entries.add((gap, const TicketsGroup(label: 'Later', rows: [])));
          entries.add((MoaSpace.s4, card(TicketRow(event: event))));
        }
        plain++;
        continue;
      }
      // A registration still waiting for its payment has no ticket to view:
      // its card says "Payment due" and offers FINISH PAYMENT, after which
      // the list is fetched again. A cancelled event's says so instead.
      entries.add((
        gap,
        _RegistrationCard(
          event: event,
          onFinishPayment: () => _finishPayment(event),
          // Back from adding the details the club asked for: the list
          // again, which no longer asks.
          onAnswersReturn: fetchFirstPage,
        ),
      ));
    }
    if (hasMore) {
      entries.add((MoaSpace.s16, const Center(child: Padding(padding: EdgeInsets.all(16.0), child: AppSpinner()))));
    }
    return NotificationListener<ScrollNotification>(
      onNotification: onFeedScroll,
      child: AppRefresh(
        onRefresh: _refreshAll,
        child: ListView.builder(
          primary: true,
          physics: const AlwaysScrollableScrollPhysics(),
          // Room for the floating tab bar.
          padding: const EdgeInsets.fromLTRB(MoaSpace.s16, 0, MoaSpace.s16, 116),
          itemCount: entries.length,
          itemBuilder: (context, i) =>
              Padding(padding: EdgeInsets.only(top: entries[i].$1), child: entries[i].$2),
        ),
      ),
    );
  }
}

/// One registration's card, told whether its event was called off: by the
/// row itself when the server says, else by the event's public page (the
/// list doesn't say today). Only the cards drawn ask, each once in a while
/// ([EventCancellationLookups]).
class _RegistrationCard extends StatefulWidget {
  const _RegistrationCard({
    required this.event,
    required this.onFinishPayment,
    this.onAnswersReturn,
    this.plain,
  });

  final Map<String, dynamic> event;
  final VoidCallback onFinishPayment;
  final VoidCallback? onAnswersReturn;

  /// T1's look for a plain registration, drawn unless the event turns out
  /// called off.
  final Widget? plain;

  @override
  State<_RegistrationCard> createState() => _RegistrationCardState();
}

class _RegistrationCardState extends State<_RegistrationCard> {
  EventCancellation? _looked;

  @override
  void initState() {
    super.initState();
    _lookUp();
  }

  @override
  void didUpdateWidget(_RegistrationCard old) {
    super.didUpdateWidget(old);
    if (_refOf(old.event) != _refOf(widget.event)) {
      _looked = null;
      _lookUp();
    }
  }

  static String _refOf(Map<String, dynamic> event) {
    final slug = event['slug'];
    final id = event['id'];
    if (slug is String && slug.trim().isNotEmpty) return slug.trim();
    return id is num ? '${id.toInt()}' : '';
  }

  Future<void> _lookUp() async {
    if (EventCancellation.of(widget.event) != null) return;
    final asked = _refOf(widget.event);
    final found = await EventCancellationLookups.instance.of(asked);
    if (!mounted || found == null || asked != _refOf(widget.event)) return;
    setState(() => _looked = found);
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final cancelled = EventCancellation.of(event) ?? _looked;
    if (cancelled == null && widget.plain != null) return widget.plain!;
    return eventCardFromJson(
      event,
      status: registeredCardStatus(event),
      ticketUrl:
          event['ticket_url'] is String ? event['ticket_url'] as String : null,
      onFinishPayment: widget.onFinishPayment,
      cancellation: EventCancellation.of(event) ?? _looked,
      onAnswersReturn: widget.onAnswersReturn,
    );
  }
}
