// Golden harness for the redesign (P8). Pumps a widget at a Figma frame size,
// light or dark, with the real fonts, real shadows, 1x pixels and a frozen
// clock, so a golden can be compared with the Figma export at 1x by
// tool/pixel/pixel_compare.py.
//
// Figma's phone frames are 393x852 (iOS) and 412x915 (Android, section K);
// page 420:1621 has no tablet frames.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const iosPhone = Size(393, 852);
const androidPhone = Size(412, 915);

/// The frozen "now" for every golden (Fri 11 Dec 2026, 10:15 IST): the same
/// clock the club dashboard's screenshots use.
final goldenNow = DateTime(2026, 12, 11, 10, 15);

const _fonts = {
  'DMSansOpsz': ['assets/fonts/DMSans-VariableFont_opsz,wght.ttf'],
  'IBMPlexMono': [
    'assets/fonts/IBMPlexMono-Regular.ttf',
    'assets/fonts/IBMPlexMono-Medium.ttf',
    'assets/fonts/IBMPlexMono-SemiBold.ttf',
  ],
  'BebasNeue': ['assets/fonts/BebasNeue-Regular.ttf'],
  'MoaSymbols': ['assets/fonts/MoaSymbols-Regular.ttf'],
};

bool _fontsLoaded = false;

/// Loads the families the tokens name (flutter_test otherwise draws boxes).
Future<void> loadMoaFonts() async {
  if (_fontsLoaded) return;
  for (final e in _fonts.entries) {
    final loader = FontLoader(e.key);
    for (final path in e.value) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(Uint8List.fromList(bytes))));
    }
    await loader.load();
  }
  _fontsLoaded = true;
}

enum GoldenTheme { light, dark }

/// Pumps [child] on a [size] canvas (1 logical px = 1 image px) under
/// [MoaTheme] for [theme], on the theme's page colour (or [background]).
/// [alignment] places a component the way its Figma export frames it.
Future<void> pumpGolden(
  WidgetTester tester,
  Widget child, {
  required Size size,
  required GoldenTheme theme,
  Alignment alignment = Alignment.topLeft,
  EdgeInsets padding = EdgeInsets.zero,
  Color? background,
  bool fill = false,
}) async {
  await loadMoaFonts();
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final data = theme == GoldenTheme.dark ? MoaTheme.dark() : MoaTheme.light();
  await withClock(Clock.fixed(goldenNow), () async {
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: data,
        home: Builder(
          builder: (context) => ColoredBox(
            color: background ?? context.moa.bg,
            child: Padding(
              padding: padding,
              // Natural size, not squeezed to the canvas: a component that
              // sets a fraction wider than Figma shows it (and the compare
              // catches it) instead of failing on a RenderFlex overflow.
              // Full-width components (fill: true) get the canvas width.
              child: Material(
                type: MaterialType.transparency,
                child: fill
                    ? Align(alignment: alignment, child: child)
                    : OverflowBox(
                        alignment: alignment,
                        minWidth: 0,
                        minHeight: 0,
                        maxWidth: double.infinity,
                        maxHeight: double.infinity,
                        child: child,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  });
  await _settleAssets(tester);
}

/// SVGs and images decode off the fake-async zone: let them finish, then
/// draw the frame that shows them.
Future<void> _settleAssets(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        final image = element.widget as Image;
        await precacheImage(image.image, element);
      }
      await Future<void>.delayed(const Duration(milliseconds: 20));
    });
    await tester.pump();
  }
}

/// `test/goldens/goldens/<name>-<light|dark>.png`.
Future<void> expectGolden(String name, GoldenTheme theme) => expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name-${theme.name}.png'),
    );

/// One golden per theme.
void goldenBoth(
  String name,
  Size size,
  Widget Function() build, {
  Alignment alignment = Alignment.topLeft,
  EdgeInsets padding = EdgeInsets.zero,
  Set<GoldenTheme> themes = const {GoldenTheme.light, GoldenTheme.dark},
  bool fill = false,
}) {
  for (final theme in themes) {
    testWidgets('$name · ${theme.name}', (tester) async {
      await withRealShadows(() async {
        await pumpGolden(tester, build(), size: size, theme: theme, alignment: alignment, padding: padding, fill: fill);
        await expectGolden(name, theme);
      });
    });
  }
}

/// Real shadows: Figma's elevations are part of the bar. flutter_test draws
/// them as solid blocks by default and checks the flag is back before the
/// test ends (before tear-downs run), hence the finally.
Future<void> withRealShadows(Future<void> Function() body) async {
  debugDisableShadows = false;
  try {
    await body();
  } finally {
    debugDisableShadows = true;
  }
}
