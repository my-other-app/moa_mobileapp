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
import 'package:finnet/features/profile/domain/entities/certificate.dart';
import 'package:finnet/shared/utils/external_links.dart';
import 'package:finnet/shared/widgets/event_card.dart' show registeredCardStatus, endedCardStatus, EventCardStatus;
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


// --- T5, past -------------------------------------------------------------

/// Showed up: checked in, or holds a certificate (a speaker, say).
bool pastAttended(Map<String, dynamic> e) => e['is_attended'] == true || Certificate.holdsCertificate(e);

/// "Sat 14 Nov · Attended" / "Sun 11 Oct · Missed".
@visibleForTesting
String? pastRowDate(Map<String, dynamic> e) {
  final at = _start(e);
  final how = pastAttended(e) ? 'Attended' : 'Missed';
  return at == null ? how : '${DateFormat('EEE d MMM').format(at)} · $how';
}

/// T5's pill: "Certificate" for one held; "Rated 4★" / "Rate it ★" where the
/// row says the person's rating (`user_rating`, null = not rated yet; older
/// servers send no such key, and the pill then just says "Attended");
/// "Certificate withdrawn" for one the club took back; "Didn’t check in"
/// for a missed one.
@visibleForTesting
String pastRowPill(Map<String, dynamic> e) {
  if (!pastAttended(e)) return 'Didn’t check in';
  // The club took it back: said, never a mark to open.
  if (Certificate.wasRevoked(e) && !Certificate.holdsCertificate(e)) return 'Certificate withdrawn';
  if (Certificate.holdsCertificate(e) && !e.containsKey('user_rating')) return 'Certificate';
  if (e.containsKey('user_rating')) {
    final rating = jsonInt(e['user_rating']);
    if (rating == null || rating <= 0) return 'Rate it ★';
    return Certificate.holdsCertificate(e) ? 'Certificate' : 'Rated $rating★';
  }
  return 'Attended';
}

/// The month label over a row: "NOVEMBER" (with the year when not this one).
String? pastMonth(Map<String, dynamic> e, {DateTime? now}) {
  final at = _start(e);
  if (at == null) return null;
  final year = (now ?? DateTime.now()).year;
  return DateFormat(at.year == year ? 'MMMM' : 'MMMM y').format(at).toUpperCase();
}

/// Where the row's certificate opens, or null.
String? pastCertificateLocation(Map<String, dynamic> e) =>
    Certificate.holdsCertificate(e) ? certificateLocationFor(jsonString(e['certificate_url'])) : null;

/// A past registration as T5's row: the award mark opens the certificate, the
/// row the event (told how it went, as the old card did).
class PastTicketRow extends StatelessWidget {
  const PastTicketRow({super.key, required this.event});

  final Map<String, dynamic> event;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final e = event;
    final certificate = pastCertificateLocation(e);
    return MoaEventRow(
      key: ValueKey('past-row-${e['id']}'),
      thumb: _poster(e, width: 88, height: 88),
      club: jsonString(jsonObject(e['club'])?['name']),
      title: jsonText(e['name'], 'Event'),
      date: pastRowDate(e),
      // Figma T5 marks even "Online" with the pin.
      place: _place(e),
      price: pastRowPill(e),
      trailing: certificate == null
          ? null
          : Semantics(
              button: true,
              label: 'View certificate',
              child: GestureDetector(
                key: ValueKey('past-certificate-${e['id']}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => context.push(certificate),
                child: MoaIcon(MoaIcons.award, size: 20, color: c.muted, lastColor: c.ink),
              ),
            ),
      onTap: () => context.push(_eventRoute(e), extra: {
        'status': endedCardStatus(e).name,
        'certificateUrl': jsonString(e['certificate_url']),
      }),
    );
  }
}

/// "2 certificates ready" / "From Build with AI and Blender 3D" for the rows
/// holding one; null when none do.
(String, String)? certificatesReadyLines(List<Map<String, dynamic>> rows) {
  final names = [
    for (final e in rows)
      if (Certificate.holdsCertificate(e)) jsonText(e['name'], 'an event'),
  ];
  if (names.isEmpty) return null;
  final title = names.length == 1 ? '1 certificate ready' : '${names.length} certificates ready';
  final from = switch (names.length) {
    1 => 'From ${names[0]}',
    2 => 'From ${names[0]} and ${names[1]}',
    _ => 'From ${names[0]}, ${names[1]} and ${names.length - 2} more',
  };
  return (title, from);
}

/// T5's list, each entry with the space above it: the certificates card, 16,
/// then month labels and rows all 4 apart.
List<(double, Widget)> pastTicketEntries(List<Map<String, dynamic>> rows,
    {DateTime? now, VoidCallback? onCertificates}) {
  final entries = <(double, Widget)>[];
  final ready = certificatesReadyLines(rows);
  if (ready != null) {
    entries.add((
      0,
      MoaCertificatesReadyCard(
        thumb: const MoaCertificateThumb(),
        title: ready.$1,
        subtitle: ready.$2,
        onTap: onCertificates,
      ),
    ));
  }
  double gap() => entries.isEmpty ? 0.0 : (entries.length == 1 && ready != null ? MoaSpace.s16 : MoaSpace.s4);
  String? month;
  for (final e in rows) {
    final m = pastMonth(e, now: now);
    if (m != null && m != month) {
      entries.add((gap(), PastMonthLabel(m)));
      month = m;
    }
    entries.add((gap(), PastTicketRow(event: e)));
  }
  return entries;
}
