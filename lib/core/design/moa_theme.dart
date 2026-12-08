import 'package:flutter/material.dart';

import 'tokens.g.dart';

export 'tokens.g.dart';

/// The redesign's ThemeData (Figma "App — Redesign" 420:1621, Design System
/// 172:11710), built only from tokens.g.dart.
///
/// Light and dark follow the phone (owner, 8 Dec). Colours and shadows the
/// ThemeData has no slot for live in the [MoaColors] and [MoaShadows]
/// extensions: read them with `context.moa` / `context.moaShadows`.
abstract final class MoaTheme {
  static ThemeData light() => _build(Brightness.light, MoaColors.light, MoaShadows.light);
  static ThemeData dark() => _build(Brightness.dark, MoaColors.dark, MoaShadows.dark);
  static ThemeData of(Brightness b) => b == Brightness.dark ? dark() : light();

  static ThemeData _build(Brightness brightness, MoaColors c, MoaShadows s) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.bgPrimarySoft,
      onPrimaryContainer: c.ink,
      secondary: c.hero,
      onSecondary: c.textOnSecondary,
      tertiary: c.linkText,
      onTertiary: c.onPrimary,
      error: c.vfBadInk,
      onError: c.onDanger,
      errorContainer: c.vfBadBg,
      onErrorContainer: c.vfBadInk,
      surface: c.bg,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      surfaceContainerLowest: c.bg,
      surfaceContainerLow: c.subtle,
      surfaceContainer: c.subtle,
      surfaceContainerHigh: c.sunken,
      surfaceContainerHighest: c.sunken,
      outline: c.fieldLine,
      outlineVariant: c.line,
      inverseSurface: c.hero,
      onInverseSurface: c.textOnSecondary,
      inversePrimary: c.accent,
      scrim: c.scrim,
      shadow: const Color(0xFF111827),
      surfaceTint: Colors.transparent,
    );

    TextStyle ink(TextStyle t) => t.copyWith(color: c.ink);
    final text = TextTheme(
      displayLarge: ink(MoaType.metricXl),
      displayMedium: ink(MoaType.metricL),
      displaySmall: ink(MoaType.titleXl),
      headlineLarge: ink(MoaType.titleXl),
      headlineMedium: ink(MoaType.titleL),
      headlineSmall: ink(MoaType.titleL),
      titleLarge: ink(MoaType.titleL),
      titleMedium: ink(MoaType.titleM),
      titleSmall: ink(MoaType.bodyMedium),
      bodyLarge: ink(MoaType.body),
      bodyMedium: ink(MoaType.body),
      bodySmall: MoaType.small.copyWith(color: c.text),
      labelLarge: ink(MoaType.bodyMedium),
      labelMedium: ink(MoaType.smallMedium),
      labelSmall: MoaType.caption.copyWith(color: c.muted),
    );

    final radius = BorderRadius.circular(MoaRadius.md);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: MoaFonts.sans,
      textTheme: text,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.line,
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: text.titleMedium,
      ),
      iconTheme: IconThemeData(color: c.ink, size: 24),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: c.onAccent,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: c.borderPrimary),
          ),
          textStyle: MoaType.buttonMd,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: c.bg,
          foregroundColor: c.ink,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
          side: BorderSide(color: c.line),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: MoaType.buttonMd,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.linkText,
          textStyle: MoaType.bodyMedium,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.sunken,
        hintStyle: MoaType.fieldValue.copyWith(color: c.text),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: c.fieldLine)),
        enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: c.fieldLine)),
        focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: c.ink)),
        errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: c.borderError)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.bg,
        selectedColor: c.accent,
        side: BorderSide(color: c.ink),
        shape: RoundedRectangleBorder(borderRadius: radius),
        labelStyle: MoaType.chipLabel.copyWith(color: c.ink),
        padding: const EdgeInsets.symmetric(horizontal: 14),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: c.scrim,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(MoaRadius.xl3)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(MoaRadius.modal)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.hero,
        contentTextStyle: MoaType.bodyMedium.copyWith(color: c.textOnSecondary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      extensions: [c, s],
    );
  }
}

extension MoaThemeContext on BuildContext {
  /// Token colours for the current brightness (falls back to light when a
  /// subtree's theme carries no [MoaColors]).
  MoaColors get moa => Theme.of(this).extension<MoaColors>() ?? MoaColors.light;
  MoaShadows get moaShadows => Theme.of(this).extension<MoaShadows>() ?? MoaShadows.light;
}

/// Gives a redesigned subtree the full [MoaTheme] for the app's current
/// brightness. Used by screens moved to the redesign while the rest of the
/// app still runs on the legacy [ThemeData] (see docs/app-redesign/PROGRESS.md, Q1).
class MoaThemeScope extends StatelessWidget {
  const MoaThemeScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).extension<MoaColors>() == MoaColors.dark ||
        MediaQuery.platformBrightnessOf(context) == Brightness.dark &&
            Theme.of(context).extension<MoaColors>() == null;
    return Theme(data: dark ? MoaTheme.dark() : MoaTheme.light(), child: child);
  }
}
