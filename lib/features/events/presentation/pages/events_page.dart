import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/events/presentation/pages/past_events_page.dart';
import 'package:finnet/features/events/presentation/pages/saved_events_tab.dart';
import 'package:finnet/features/events/presentation/pages/upcoming_events_page.dart';
import 'package:finnet/features/events/presentation/redesign/tickets_view.dart';
import 'package:finnet/shared/widgets/custom_search_delegate.dart';
import 'package:flutter/material.dart';

/// The Tickets tab (Figma T1 546:23334): "My tickets", search, and
/// Upcoming / Past / Saved. Each tab draws its own list (and paging) under
/// the header.
class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  static const tabKeys = [ValueKey('tickets-upcoming'), ValueKey('tickets-past'), ValueKey('tickets-saved')];

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  int _tab = 0;

  /// The search is for the tab showing (Saved searches registrations too).
  void _search() {
    showSearch(
      context: context,
      delegate: EventSearchDelegate(filterType: _tab == 1 ? 'past' : 'registered'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MoaThemeScope(
      child: Builder(builder: (context) {
        final c = context.moa;
        return ColoredBox(
          color: c.bg,
          child: SafeArea(
            bottom: false,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, MoaSpace.s16),
                child: TicketsHeader(tab: _tab, onTab: (t) => setState(() => _tab = t), onSearchTap: _search),
              ),
              Expanded(
                // One list at a time (each is the primary scroll view; the
                // feeds' saved first pages make a return quick).
                child: switch (_tab) {
                  1 => PastEventsPage(key: EventsPage.tabKeys[1]),
                  2 => SavedEventsTab(key: EventsPage.tabKeys[2]),
                  _ => UpcomingEventsPage(key: EventsPage.tabKeys[0], onShowSaved: () => setState(() => _tab = 2)),
                },
              ),
            ]),
          ),
        );
      }),
    );
  }
}
