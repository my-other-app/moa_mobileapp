import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/events/domain/event_page_rules.dart';
import 'package:finnet/features/events/presentation/pages/ticket_view_page.dart';
import 'package:finnet/features/events/presentation/providers/event_page_provider.dart';
import 'package:finnet/features/events/presentation/redesign/registration_result_view.dart';
import 'package:finnet/features/events/presentation/utils/event_calendar.dart';
import 'package:finnet/shared/motion.dart';
import 'package:finnet/shared/widgets/event_poster_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Figma E8 "You're in": the registration is made. The ticket's summary,
/// View ticket and Add to calendar; the date and place come from the
/// event's page (`eventPageDetailsProvider`, saved then fresh).
class RegSuccessfullPage extends ConsumerStatefulWidget {
  final String? ticketId;
  final String? eventName;
  final int? eventId;
  final String? eventDateTime;
  final String? fullName;

  /// The ticket type it was bought as ("Early bird"), when the event sells
  /// more than one.
  final String? ticketType;

  /// Where the ticket was emailed, and what was paid ("₹499"), when known.
  final String? email;
  final String? paid;

  const RegSuccessfullPage({
    super.key,
    this.ticketId,
    this.eventName,
    this.eventId,
    this.eventDateTime,
    this.fullName,
    this.ticketType,
    this.email,
    this.paid,
  });

  @override
  ConsumerState<RegSuccessfullPage> createState() => _RegSuccessfullPageState();
}

class _RegSuccessfullPageState extends ConsumerState<RegSuccessfullPage> {
  void _navigateToTicket() {
    // The registration's `event_datetime`, in the phone's time: the ticket
    // shows its hour and day.
    final eventDateTime = jsonDate(widget.eventDateTime);

    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => TicketViewPage(
          ticketId: widget.ticketId!,
          eventName: widget.eventName ?? 'Event',
          eventDateTime: eventDateTime,
          ticketHolderName: widget.fullName,
          ticketType: widget.ticketType,
        ),
        // The ticket rises a little as it fades in, on the app's timing.
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final eased = CurvedAnimation(parent: animation, curve: Motion.curve);
          return FadeTransition(
            opacity: eased,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.04),
                end: Offset.zero,
              ).animate(eased),
              child: child,
            ),
          );
        },
        transitionDuration: motionDuration(context, Motion.slow),
      ),
    );
  }

  Future<void> _addToCalendar(DateTime start, String? place, bool online) async {
    final entry = calendarEntryFor(
      name: widget.eventName ?? 'Event',
      startsAt: start,
      isOnline: online,
      locationName: place,
    );
    if (entry == null) return;
    final outcome = await addToCalendarWith(ref, entry);
    if (outcome == CalendarOutcome.failed && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Couldn't open your calendar")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.eventId;
    final page = id == null ? null : ref.watch(eventPageDetailsProvider('$id')).valueOrNull;
    final start = jsonDate(widget.eventDateTime) ?? page?.startsAt;
    final online = page?.isOnline ?? false;
    final place = online ? 'Online' : page?.locationName;
    final meta = [if (start != null) eventTileDate(start), if (place != null && place.isNotEmpty) place].join(' · ');
    return MoaThemeScope(
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: context.moa.bg,
          body: SafeArea(
            bottom: false,
            child: RegistrationDoneView(
              email: widget.email,
              thumb: EventPosterImage(eventId: id ?? 0, startsAt: start, isOnline: online, slot: PosterSlot.thumb),
              eventName: widget.eventName ?? page?.name ?? 'Event',
              eventMeta: meta.isEmpty ? null : meta,
              rows: [
                if (widget.ticketType != null) ('Ticket', widget.ticketType!),
                if ((widget.fullName ?? '').isNotEmpty) ('Name', widget.fullName!),
                if (start != null) ('Check-in', '${eventTileDate(start)} · ${eventTimeLabel(start)}'),
                if (widget.paid != null) ('Paid', widget.paid!),
              ],
              onViewTicket: widget.ticketId == null ? null : _navigateToTicket,
              onAddToCalendar: start == null || start.isBefore(DateTime.now())
                  ? null
                  : () => _addToCalendar(start, place, online),
              onClose: () => context.canPop() ? context.pop() : context.go('/events'),
            ),
          ),
        ),
      ),
    );
  }
}
