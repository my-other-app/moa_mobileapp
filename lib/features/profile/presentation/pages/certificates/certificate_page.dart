import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_empty.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/profile/domain/entities/certificate.dart';
import 'package:finnet/features/profile/presentation/pages/certificates/certificate_list_view.dart';
import 'package:finnet/features/profile/presentation/providers/certificates_provider.dart';
import 'package:finnet/features/profile/presentation/redesign/certificates_view.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';

/// My certificates (Figma T8; empty T10): search, PINNED / ALL
/// CERTIFICATES, the rows, and a floating sort.
class CertificatePage extends ConsumerStatefulWidget {
  const CertificatePage({super.key});

  @override
  ConsumerState<CertificatePage> createState() => _CertificatePageState();
}

class _CertificatePageState extends ConsumerState<CertificatePage> {
  /// ALL CERTIFICATES first, as Figma.
  int _tab = 1;
  late final _search = TextEditingController(text: ref.read(certificateSearchProvider));

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _query(String q) => ref.read(certificateSearchProvider.notifier).state = q;

  Future<void> _sort() async {
    final current = ref.read(certificateSortProvider);
    final chosen = await showModalBottomSheet<CertificateSort>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => CertificateSortSheet(current: current),
    );
    if (chosen != null) ref.read(certificateSortProvider.notifier).state = chosen;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final pinnedOnly = _tab == 0;
    // Each listed certificate's render and PDF, kept in the background.
    ref.watch(certificatesKeptProvider);
    final paged = ref.watch(certificatesPagedProvider.select((s) => (
          loading: s.isLoading,
          error: s.error,
          more: s.hasMore,
          loadingMore: s.isLoadingMore,
          any: s.items.isNotEmpty,
        )));
    final notifier = ref.read(certificatesPagedProvider.notifier);
    final query = ref.watch(certificateSearchProvider);
    final sort = ref.watch(certificateSortProvider);
    final needAll = certificatesNeedAll(query: query, sort: sort, pinnedOnly: pinnedOnly);
    final shown = ref.watch(shownCertificatesProvider(pinnedOnly));

    if (needAll && paged.more) {
      // A search or another order is over the whole list: read the rest,
      // after this frame.
      Future.microtask(notifier.loadAll);
    }

    Widget spinner() => const Padding(padding: EdgeInsets.all(32), child: Center(child: AppSpinner()));
    final content = <Widget>[];
    Widget? below;
    if (paged.loading) {
      content.add(spinner());
    } else if (paged.error != null) {
      content.add(MoaEmptyState(
        title: 'COULDN’T LOAD CERTIFICATES',
        body: 'Check your connection and try again.',
        actionLabel: 'TRY AGAIN',
        onAction: notifier.load,
      ));
    } else if (shown.isEmpty) {
      if (paged.more || paged.loadingMore) {
        content.add(spinner());
      } else if (query.trim().isNotEmpty) {
        // Three different nothings: your search matched none, you have
        // pinned none, or you have none.
        content.add(MoaEmptyState(
          title: 'NOTHING MATCHES',
          body: 'Nothing matches “${query.trim()}”. Try a different event, club or type.',
        ));
      } else if (pinnedOnly && paged.any) {
        content.add(const MoaEmptyState(
          title: 'NO PINNED CERTIFICATES',
          body: 'Open a certificate and tap Pin it to keep it here.',
        ));
      } else {
        content.add(MoaEmptyState(
          title: 'NO CERTIFICATES YET',
          body: 'Attend an event and your certificate lands here as soon as the organiser issues it.',
          actionLabel: 'EXPLORE EVENTS',
          actionKey: const ValueKey('certificates-explore'),
          onAction: () => context.go('/explore'),
        ));
      }
    } else {
      for (final certificate in shown) {
        content.add(MoaCertificateRow(
          key: ValueKey('certificate-${certificate.ticketId}'),
          // The club's render as kept on the phone, never the app's drawing.
          thumb: CertificateThumbnail(ticketId: certificate.ticketId),
          // Figma: the event's name alone.
          title: certificate.eventName,
          meta: certificateRowMeta(certificate),
          date: certificateRowDate(certificate.issuedOn),
          onTap: () => context.push(
            '/profile/certificates/${certificate.ticketId}',
            extra: {'certificate': certificate},
          ),
        ));
      }
      if (paged.more) {
        // The end of what is read: the next page, once.
        Future.microtask(notifier.loadMore);
        below = spinner();
      }
    }

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: AppRefresh(
          onRefresh: notifier.refresh,
          child: CertificatesView(
            physics: const AlwaysScrollableScrollPhysics(),
            tab: _tab,
            onTab: (t) => setState(() => _tab = t),
            showSearch: paged.any,
            search: _search,
            onSearch: _query,
            onSearchChanged: _query,
            sortLabel: shown.length > 1 ? 'SORT · ${certificateSortShort(sort)}' : null,
            onSort: _sort,
            content: content,
            below: below,
            onVerify: () => context.push('/verify/certificates'),
          ),
        ),
      ),
    );
  }
}

/// "Club · Type", either alone when the other is missing.
String? certificateRowMeta(Certificate c) {
  final parts = [
    for (final p in [c.clubName, c.eventType])
      if (p != null && p.trim().isNotEmpty) p.trim(),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

/// "14 Nov 2026", as the design shows it.
String certificateRowDate(DateTime date) => '${date.day} ${_months[date.month - 1]} ${date.year}';

/// The sort button's word: "NEWEST", "OLDEST", "NAME A–Z", "CLUB A–Z".
String certificateSortShort(CertificateSort sort) => switch (sort) {
      CertificateSort.newest => 'NEWEST',
      CertificateSort.oldest => 'OLDEST',
      CertificateSort.nameAZ => 'NAME A–Z',
      CertificateSort.clubAZ => 'CLUB A–Z',
    };

/// Sort by: one radio card per order.
class CertificateSortSheet extends StatelessWidget {
  const CertificateSortSheet({super.key, required this.current});

  final CertificateSort current;

  @override
  Widget build(BuildContext context) {
    return MoaSheetFrame(
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const MoaSheetHeader(title: 'Sort by'),
          Padding(
            padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, MoaSpace.s16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final (i, option) in CertificateSort.values.indexed) ...[
                if (i > 0) const SizedBox(height: MoaSpace.s8),
                MoaRadioCard(
                  key: ValueKey('sort-${option.name}'),
                  title: option.label,
                  selected: option == current,
                  onTap: () => Navigator.of(context).pop(option),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}

