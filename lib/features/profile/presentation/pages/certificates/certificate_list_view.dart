import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:finnet/features/profile/presentation/pages/certificates/no_certificate_page.dart';
import 'package:finnet/features/profile/presentation/providers/certificates_provider.dart';
import 'package:finnet/shared/widgets/certificate_list_card.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/app_refresh.dart';

/// The list behind both the ALL and PINNED tabs.
///
/// Both tabs used to return NoCertificatePage() unconditionally, with
/// hardcoded cards commented out beneath, and neither made a request. A
/// user with certificates saw the same empty screen as one without.
class CertificateListView extends ConsumerWidget {
  /// When true, only pinned certificates are shown.
  final bool pinnedOnly;

  const CertificateListView({super.key, this.pinnedOnly = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Each listed certificate's render and PDF, kept in the background.
    ref.watch(certificatesKeptProvider);
    final paged = ref.watch(certificatesPagedProvider.select((s) => (
          loading: s.isLoading,
          error: s.error,
          more: s.hasMore,
          loadingMore: s.isLoadingMore,
        )));
    final notifier = ref.read(certificatesPagedProvider.notifier);
    final query = ref.watch(certificateSearchProvider);
    final needAll = ref.watch(certificateSortProvider.select((sort) =>
        certificatesNeedAll(query: query, sort: sort, pinnedOnly: pinnedOnly)));
    // Searched, sorted and pinned once per change, in a provider.
    final shown = ref.watch(shownCertificatesProvider(pinnedOnly));

    if (needAll && paged.more) {
      // A search or another order is over the whole list: read the rest,
      // after this frame.
      Future.microtask(notifier.loadAll);
    }

    if (paged.loading) return const Center(child: AppSpinner());
    if (paged.error != null) {
      return _CertificatesError(onRetry: notifier.load);
    }

    if (shown.isEmpty) {
      if (paged.more || paged.loadingMore) {
        return const Center(child: AppSpinner());
      }
      // Three different nothings, and they mean different things: you
      // have none, you have pinned none, or your search matched none.
      if (query.trim().isNotEmpty) {
        return _EmptyMessage(
          icon: Icons.search_off,
          title: 'Nothing matches "${query.trim()}"',
          subtitle: 'Try a different event, club or type.',
        );
      }
      if (pinnedOnly) {
        return const _EmptyMessage(
          icon: Icons.push_pin_outlined,
          title: 'No pinned certificates',
          subtitle: 'Open a certificate and tap Pin It to keep it here.',
        );
      }
      return const NoCertificatePage();
    }

    final footer = paged.more ? 1 : 0;
    return AppRefresh(
      onRefresh: notifier.refresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: shown.length + footer,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          if (index >= shown.length) {
            // The end of what is read: the next page, once.
            Future.microtask(notifier.loadMore);
            return const Center(child: AppSpinner());
          }
          final certificate = shown[index];

          return CertificateListCard(
            // The whole certificate, at its own shape, in a slot as
            // wide as one: cropped to a square it was a strip of its
            // middle, which looked nothing like what the club sent.
            leadingWidth: CertificateListCard.documentWidth,
            leading: CertificateThumbnail(ticketId: certificate.ticketId),
            title: certificate.title,
            organization: certificate.clubName ?? '',
            type: certificate.eventType ?? '',
            date: _formatDate(certificate.issuedOn),
            imageUrl: certificate.thumbnailUrl ?? '',
            onTap: () => context.push(
              '/profile/certificates/${certificate.ticketId}',
              extra: {'certificate': certificate},
            ),
          );
        },
      ),
    );
  }
}

/// A certificate in the list: the club's render as kept on the phone (the
/// same file the certificate screen shows), or a plain slot until it is
/// there -- never the app's drawing, which looks nothing like what the
/// club designed.
class CertificateThumbnail extends ConsumerWidget {
  const CertificateThumbnail({super.key, required this.ticketId});

  final String ticketId;

  static const blankKey = ValueKey('certificate-thumbnail-blank');
  static const renderedKey = ValueKey('certificate-thumbnail-rendered');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bytes = ref.watch(keptCertificateImageProvider(ticketId)).valueOrNull;
    if (bytes == null) {
      return const ColoredBox(
        key: blankKey,
        color: Color(0xFFEFEFEF),
        child: Center(
          child: Icon(Icons.workspace_premium_outlined,
              size: 20, color: Colors.black38),
        ),
      );
    }
    return Image.memory(
      bytes,
      key: renderedKey,
      fit: BoxFit.contain,
      cacheWidth: 480,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) =>
          const ColoredBox(color: Color(0xFFEFEFEF)),
    );
  }
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// "29 Jan 2024", as the design shows it.
String _formatDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

class _EmptyMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}

class _CertificatesError extends StatelessWidget {
  final VoidCallback onRetry;

  const _CertificatesError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              "Couldn't load certificates",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey[800],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
