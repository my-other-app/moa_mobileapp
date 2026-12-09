import 'package:finnet/core/design/moa_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light and dark carry the token extensions', () {
    expect(MoaTheme.light().extension<MoaColors>(), same(MoaColors.light));
    expect(MoaTheme.dark().extension<MoaColors>(), same(MoaColors.dark));
    expect(MoaTheme.dark().brightness, Brightness.dark);
    expect(MoaTheme.light().extension<MoaShadows>(), same(MoaShadows.light));
  });

  test('values follow tokens.json and the owner decisions', () {
    // Secondary text grey: #6b7280 in every product (owner, 8 Dec).
    expect(MoaColors.light.muted, const Color(0xFF6B7280));
    expect(MoaColors.dark.muted, const Color(0xFF8A918D));
    // Dark inherits light where tokens.json has no dark value (CSS cascade).
    expect(MoaColors.dark.accent, MoaColors.light.accent);
    // color-mix(var(--dc-link) 18%) follows --dc-link into dark.
    expect(MoaColors.dark.focusHalo, const Color(0x2E7FBBE8));
    expect(MoaSpace.s16, 16);
    expect(MoaRadius.md, 8);
    expect(MoaRadius.xl2, 18);
    expect(MoaMotion.durBase, const Duration(milliseconds: 220));
    expect(MoaType.titleXl.fontFamily, 'DMSansOpsz');
    expect(MoaType.titleXl.letterSpacing, -0.3);
    expect(MoaType.metricL.fontFamily, 'IBMPlexMono');
    expect(MoaType.uppercase, contains('eyebrow'));
  });

  testWidgets('the app follows the phone: ThemeMode.system picks dark tokens',
      (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    late MoaColors seen;
    await tester.pumpWidget(MaterialApp(
      theme: MoaTheme.light(),
      darkTheme: MoaTheme.dark(),
      themeMode: ThemeMode.system,
      home: Builder(builder: (context) {
        seen = context.moa;
        return const SizedBox();
      }),
    ));
    expect(seen, same(MoaColors.dark));
  });
}
