import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/app/router/app_router.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/themes/app_theme.dart';
import 'package:finnet/shared/widgets/offline_banner.dart';

/// Root application widget.
///
/// This widget sets up the MaterialApp with:
/// - GoRouter for navigation
/// - Theme configuration
/// - Debug banner settings
class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'My Other App',
      // Dark follows the phone (owner, 8 Dec). Until each screen is moved to
      // the redesign (P9), both modes keep the legacy look so unconverted
      // screens never draw half-dark; they only differ in the redesign
      // tokens they carry (context.moa), and MoaThemeScope gives a converted
      // subtree the full MoaTheme. P9's last step swaps in MoaTheme.light()
      // and MoaTheme.dark() here.
      theme: AppTheme.themeData()
          .copyWith(extensions: const [MoaColors.light, MoaShadows.light]),
      darkTheme: AppTheme.themeData()
          .copyWith(extensions: const [MoaColors.dark, MoaShadows.dark]),
      themeMode: ThemeMode.system,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      // Every screen, sign-in included, says when the server is out of
      // reach; the screens with a saved copy go on showing it.
      builder: (context, child) =>
          OfflineBanner(child: child ?? const SizedBox.shrink()),
    );
  }
}
