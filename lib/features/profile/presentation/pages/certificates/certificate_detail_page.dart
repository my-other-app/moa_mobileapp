import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:finnet/core/cache/document_cache.dart';
import 'package:finnet/core/config/env/env.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/profile/data/certificate_documents.dart';
import 'package:finnet/features/profile/domain/entities/certificate.dart';
import 'package:finnet/features/profile/domain/entities/certificate_style.dart';
import 'package:finnet/features/profile/presentation/pages/certificates/certificate_page.dart' show certificateRowDate;
import 'package:finnet/features/profile/presentation/pages/certificates/certificate_preview.dart';
import 'package:finnet/features/profile/presentation/pages/certificates/certificate_render.dart';
import 'package:finnet/features/profile/presentation/providers/certificates_provider.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/profile/presentation/redesign/certificate_detail_view.dart';
import 'package:finnet/features/profile/presentation/utils/certificate_share.dart';
import 'package:finnet/shared/widgets/club_logo.dart';

/// Opens the PDF at a path in the phone's own viewer: true when one opened
/// it. A provider so a test can see what would have been opened.
typedef CertificatePdfOpener = Future<bool> Function(String path);

final certificatePdfOpenerProvider = Provider<CertificatePdfOpener>(
  (ref) => (path) async => (await OpenFilex.open(path)).type == ResultType.done,
);

/// One certificate (Figma T9): the render, the event, its ID, the club,
/// four facts, a line on checking it, DOWNLOAD PDF and LINKEDIN.
class CertificateDetailPage extends ConsumerWidget {
  final Certificate certificate;

  const CertificateDetailPage({super.key, required this.certificate});

  /// The PDF, kept on the phone and fetched again only when the server's
  /// ETag says it changed (a new design, a corrected name, a revocation),
  /// opened in the system's viewer -- which can save and share it, and
  /// works offline from the kept copy. It is fetched signed in, by the
  /// ticket id.
  ///
  /// Without a viewer, or without the PDF, the browser -- at the PDF's
  /// public address, by the certificate's public id, since the browser is
  /// not signed in. With no public id, or no network and nothing kept, a
  /// note rather than a browser that cannot load it either.
  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final openPdf = ref.read(certificatePdfOpenerProvider);
    try {
      final pdf = await ref
          .read(certificateDocumentsProvider)
          .pdf(certificate.ticketId);
      if (!pdf.current) {
        messenger.showSnackBar(const SnackBar(
            content: Text('Offline — this is your saved copy')));
      }
      if (await openPdf(pdf.file.path)) return;
    } catch (e) {
      debugPrint('Certificate PDF unavailable, opening the link: $e');
      if (e is DioException && DocumentCache.noAnswer(e)) {
        messenger.showSnackBar(const SnackBar(
            content: Text(
                "You're offline, and this PDF hasn't been saved yet")));
        return;
      }
    }
    // externalApplication: a PDF belongs in the browser or a viewer, not an
    // in-app webview that cannot save it.
    final url = certificate.publicPdfUrl(Env.apiBaseUrl);
    var launched = false;
    if (url != null) {
      try {
        launched = await launchUrl(Uri.parse(url),
            mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!launched) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open the certificate')),
      );
    }
  }

  /// LinkedIn's "Add licence or certification" form, filled in: the
  /// event, the club, the month it was issued, its page and its number.
  static Uri linkedInAddUrl(Certificate certificate) => Uri.https('www.linkedin.com', '/profile/add', {
        'startTask': 'CERTIFICATION_NAME',
        'name': certificate.eventName,
        if (certificate.clubName != null) 'organizationName': certificate.clubName!,
        'issueYear': '${certificate.issuedOn.year}',
        'issueMonth': '${certificate.issuedOn.month}',
        if (certificate.shareUrl != null) 'certUrl': certificate.shareUrl!,
        if (certificate.number != null) 'certId': certificate.number!,
      });

  Future<void> _linkedIn(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    var launched = false;
    try {
      launched = await launchUrl(linkedInAddUrl(certificate), mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!launched) messenger.showSnackBar(const SnackBar(content: Text('Could not open LinkedIn')));
  }

  /// ⋯: share (only with the page the server gave it -- no address is made
  /// up), and the PDF in the phone's viewer.
  Future<void> _more(BuildContext context, WidgetRef ref) async {
    final c = context.moa;
    Widget row(String label, MoaIcons icon, VoidCallback onTap, {Key? key}) => ListTile(
          key: key,
          leading: MoaIcon(icon, size: 20, color: c.ink),
          title: Text(label, style: MoaType.bodyStrong.copyWith(color: c.ink)),
          onTap: () {
            Navigator.of(context).pop();
            onTap();
          },
        );
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.bg,
      builder: (_) => MoaThemeScope(
        child: SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (canShareCertificate(certificate))
              row('Share certificate', MoaIcons.share, () => shareCertificate(context, ref, certificate),
                  key: const ValueKey('certificate-share')),
            row('Open the PDF', MoaIcons.externalLink, () => _open(context, ref)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinned = ref.watch(pinnedCertificatesProvider);
    final style = ref.watch(certificateStyleProvider(certificate.ticketId));
    // The profile loads itself, so the name is here without this screen
    // having to ask for it.
    final recipient = ref.watch(profileProvider).profile?.fullName;
    // Used only if the club's render cannot be had at all, marked as a
    // preview.
    final placeholder = CertificatePreview(
      certificate: certificate,
      style: style.valueOrNull ?? CertificateStyle.fallback,
      recipientName: recipient,
    );
    final number = certificate.number;
    final verifyCode = certificate.verifyCode;
    final logo = certificate.clubLogoUrl;

    return Scaffold(
      backgroundColor: context.moa.bg,
      body: SafeArea(
        bottom: false,
        child: CertificateDetailView(
          // The club's own render, at its own shape, kept on the phone under
          // the certificate's id (and deleted at sign-out), so it opens
          // offline. The app's drawing only when there is no render.
          preview: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: CertificateRender(certificate: certificate, fallback: placeholder),
          ),
          title: certificate.eventName,
          // The number printed beside the QR, which is what anyone checks
          // it by, as the server sent it; none when it sent none.
          number: number,
          onCopyNumber: number == null
              ? null
              : () {
                  Clipboard.setData(ClipboardData(text: number));
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text('Certificate ID copied')));
                },
          clubName: certificate.clubName,
          clubLogo: logo == null || logo.isEmpty
              ? null
              : ClubLogo(url: logo, size: 36, radius: 8, fallback: const SizedBox.shrink()),
          issued: certificateRowDate(certificate.issuedOn),
          type: certificate.eventType ?? 'Event',
          pinned: pinned.contains(certificate.ticketId),
          onPin: () => ref.read(pinnedCertificatesProvider.notifier).toggle(certificate.ticketId),
          onVerify: verifyCode == null
              ? null
              : () => context.push('/verify/certificates/${Uri.encodeComponent(verifyCode)}'),
          onDownload: () => _open(context, ref),
          onLinkedIn: () => _linkedIn(context),
          onMore: () => _more(context, ref),
        ),
      ),
    );
  }
}
