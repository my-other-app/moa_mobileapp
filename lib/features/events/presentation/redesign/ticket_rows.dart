// T1's rows from `/events/list?is_registered=true` items: the next ticket as
// MoaTicketNextCard, the rest as MoaEventRow with a QR that opens the ticket.
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/events/domain/entities/saved_ticket.dart';
import 'package:finnet/features/events/domain/missing_answers.dart';
import 'package:finnet/features/events/domain/ticketing.dart';
import 'package:finnet/features/events/presentation/pages/saved_ticket_page.dart' show ticketRoute;
import 'package:finnet/features/events/presentation/redesign/tickets_view.dart';
import 'package:finnet/shared/utils/external_links.dart';
import 'package:finnet/shared/widgets/event_card.dart' show registeredCardStatus, EventCardStatus;
import 'package:finnet/shared/widgets/event_poster_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// A registration T1 draws in the new look: registered (not awaiting the
/// payment, not taken back), not called off, nothing asked of the guest,
/// and with a ticket to show. Anything else keeps its own card.
bool isPlainTicket(Map<String, dynamic> event) =>
    registeredCardStatus(event) == EventCardStatus.registered &&
    EventCancellation.of(event) == null &&
    AnswersNeeded.fromJson(event['answers_needed']) == null &&
    ticketCodeFromUrl(jsonString(event['ticket_url'])) != null;

DateTime? _start(Map<String, dynamic> e) => DateTime.tryParse(jsonString(e['event_datetime']) ?? '')?.toLocal();

String? _when(Map<String, dynamic> e) {
  final at = _start(e);
  return at == null ? null : DateFormat('EEE d MMM · h:mm a').format(at);
}

bool _online(Map<String, dynamic> e) => e['is_online'] == true;

String? _place(Map<String, dynamic> e) {
  final where = jsonString(e['location_name'])?.trim();
  if (_online(e)) return where == null || where.isEmpty ? 'Online' : 'Online · $where';
  return where == null || where.isEmpty ? null : where;
}

/// The row's pill, as Figma: "₹199 paid" from the row's `paid_amount`, else
/// the ticket's name ("Student pass", `ticket_type_name`), else "Free" /
/// "Paid" (backend batch 9 item 9 adds both fields; older servers send
/// neither).
@visibleForTesting
String? ticketRowPrice(Map<String, dynamic> e) {
  final amount = jsonDouble(e['paid_amount']);
  if (amount != null && amount > 0) {
    final whole = amount == amount.roundToDouble();
    return '₹${NumberFormat(whole ? '#,##,##0' : '#,##,##0.00', 'en_IN').format(amount)} paid';
  }
  final type = jsonString(e['ticket_type_name'])?.trim();
  if (type != null && type.isNotEmpty) return type;
  if (e['has_fee'] != true) return 'Free';
  return e['is_paid'] == true ? 'Paid' : null;
}

/// "Starts in 3 days" by calendar days; null once it has started.
String? ticketCountdown(DateTime? start, DateTime now) {
  if (start == null || !start.isAfter(now)) return null;
  final days = DateTime(start.year, start.month, start.day).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (days <= 0) {
    final hours = start.difference(now).inHours;
    return hours < 1 ? 'Starts soon' : 'Starts in $hours ${hours == 1 ? 'hour' : 'hours'}';
  }
  return days == 1 ? 'Starts tomorrow' : 'Starts in $days days';
}

Widget _poster(Map<String, dynamic> e, {double? width, double? height}) {
  final category = jsonObject(e['category']);
  return EventPosterImage(
    poster: e['poster'],
    eventId: e['id'],
    categoryId: category?['id'],
    categoryName: jsonString(category?['name']),
    startsAt: _start(e),
    isOnline: _online(e),
    width: width,
    height: height,
  );
}

String _eventRoute(Map<String, dynamic> e) => '/events/${jsonString(e['slug']) ?? jsonInt(e['id']) ?? 0}';

void _openTicket(BuildContext context, Map<String, dynamic> e) {
  final code = ticketCodeFromUrl(jsonString(e['ticket_url']));
  context.push(code == null ? _eventRoute(e) : ticketRoute(code));
}

/// The next ticket, as a card.
class TicketNextCard extends StatelessWidget {
  const TicketNextCard({super.key, required this.event, this.now});

  final Map<String, dynamic> event;

  /// The clock (tests); null: now.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final e = event;
    final place = _place(e);
    final where = jsonString(e['location_name'])?.trim();
    return MoaTicketNextCard(
      key: ValueKey('ticket-next-${e['id']}'),
      poster: _poster(e),
      countdown: ticketCountdown(_start(e), now ?? DateTime.now()),
      title: jsonText(e['name'], 'Event'),
      meta: [if (_when(e) case final w?) w, if (place != null) place].join(' · '),
      onShowTicket: () => _openTicket(context, e),
      onDirections: _online(e) || where == null || where.isEmpty
          ? null
          : () => openExternally(Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': where})),
      onTap: () => context.push(_eventRoute(e)),
    );
  }
}

/// A later ticket, as a row: the QR opens it.
class TicketRow extends StatelessWidget {
  const TicketRow({super.key, required this.event});

  final Map<String, dynamic> event;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final e = event;
    return MoaEventRow(
      key: ValueKey('ticket-row-${e['id']}'),
      thumb: _poster(e, width: 88, height: 88),
      club: jsonString(jsonObject(e['club'])?['name']),
      title: jsonText(e['name'], 'Event'),
      date: _when(e),
      place: _place(e),
      placeIcon: _online(e) ? MoaIcons.video : MoaIcons.mapPin,
      price: ticketRowPrice(e),
      trailing: Semantics(
        button: true,
        label: 'Show ticket',
        child: GestureDetector(
          key: ValueKey('ticket-qr-${e['id']}'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _openTicket(context, e),
          child: Padding(padding: const EdgeInsets.all(4), child: MoaIcon(MoaIcons.qrCode, size: 20, color: c.muted)),
        ),
      ),
      onTap: () => context.push(_eventRoute(e)),
    );
  }
}

/// "Later": the rows after the next card.
Widget ticketsLater(List<Widget> rows) => TicketsGroup(label: 'Later', rows: rows);
