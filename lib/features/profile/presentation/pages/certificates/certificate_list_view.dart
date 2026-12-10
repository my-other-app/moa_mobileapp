import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/profile/presentation/providers/certificates_provider.dart';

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
      return ColoredBox(
        key: blankKey,
        color: context.moa.sunken,
        child: Center(child: MoaIcon(MoaIcons.award, size: 20, color: context.moa.muted)),
      );
    }
    return Image.memory(
      bytes,
      key: renderedKey,
      fit: BoxFit.contain,
      cacheWidth: 480,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => ColoredBox(color: context.moa.sunken),
    );
  }
}
