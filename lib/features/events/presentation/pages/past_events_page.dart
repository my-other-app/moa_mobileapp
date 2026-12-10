import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/events/presentation/redesign/ticket_rows.dart';
import 'package:finnet/features/events/presentation/utils/saved_feed.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/widgets/shimmer_widgets.dart';
import 'package:finnet/features/events/presentation/pages/no_past_events_page.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';

/// My tickets → Past (Figma T5 548:24982): the certificates ready, then the
/// ended registrations by month as rows.
class PastEventsPage extends StatefulWidget {
  const PastEventsPage({super.key});

  @override
  State<PastEventsPage> createState() => _PastEventsPageState();
}

class _PastEventsPageState extends State<PastEventsPage>
    with AutomaticKeepAliveClientMixin, SavedFirstPageFeed<PastEventsPage> {
  @override
  bool get wantKeepAlive => true;

  @override
  String feedPage(int offset) =>
      '/events/list?is_registered=true&is_ended=true&offset=$offset&limit=${SavedFirstPageFeed.pageSize}';

  /// The person's own registrations: encrypted.
  @override
  CachePolicy get feedPolicy => CachePolicy.personalKept;

  @override
  String get feedErrorFallback => 'Could not load past events.';

  @override
  void initState() {
    super.initState();
    fetchFirstPage();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (isLoading) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            ShimmerEventCard(),
            SizedBox(height: 32),
            ShimmerEventCard(),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return ErrorView(message: errorMessage, onRetry: fetchFirstPage);
    }

    if (events.isEmpty) {
      return NoPastEventsPage();
    }

    final rows = [
      for (final raw in events) Map<String, dynamic>.from(raw as Map? ?? const <String, dynamic>{}),
    ];
    final entries = pastTicketEntries(rows, onCertificates: () => context.push('/profile/certificates'));
    if (hasMore) {
      entries.add((MoaSpace.s16, const Center(child: Padding(padding: EdgeInsets.all(16.0), child: AppSpinner()))));
    }

    return NotificationListener<ScrollNotification>(
      onNotification: onFeedScroll,
      child: AppRefresh(
        onRefresh: fetchFirstPage,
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
