// Goldens for the redesign's base primitives, each at the size of its Figma
// export in test/figma_refs (compare: tool/pixel/compare_goldens.sh).
//
//   flutter test test/goldens --update-goldens   # re-record
@Tags(['golden'])
library;

import 'dart:io';

import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_next_event_card.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

void main() {
  // Mobile Button (516:3759), Design System masters: light only in Figma.
  const lightOnly = {GoldenTheme.light};
  for (final (name, size, variant, s) in [
    ('button-primary-md', const Size(94, 44), MoaButtonVariant.primary, MoaButtonSize.md),
    ('button-primary-sm', const Size(77, 36), MoaButtonVariant.primary, MoaButtonSize.sm),
    ('button-ghost-md', const Size(94, 44), MoaButtonVariant.ghost, MoaButtonSize.md),
    ('button-ink-md', const Size(92, 44), MoaButtonVariant.ink, MoaButtonSize.md),
    ('button-danger-md', const Size(92, 44), MoaButtonVariant.danger, MoaButtonSize.md),
  ]) {
    goldenBoth(name, size, () => MoaButton(label: 'Button', onPressed: _noop, variant: variant, size: s));
  }

  // Mobile Chip (516:3878).
  goldenBoth('chip-default', const Size(67, 38), () => const MoaChip(label: 'Label'));
  goldenBoth('chip-selected', const Size(89, 38), () => const MoaChip(label: 'Label', selected: true));

  // Mobile Search Bar (516:3856): master states, and Home's bar (H1, 303 wide).
  goldenBoth('search-default', const Size(420, 42),
      () => const MoaSearchField(hint: 'Search events, clubs, topics', actionLabel: 'Search'), themes: lightOnly, fill: true);
  goldenBoth('search-focus', const Size(420, 42),
      () => const MoaSearchField(hint: 'Search events, clubs, topics', actionLabel: 'Search', debugFocused: true), themes: lightOnly, fill: true);
  goldenBoth('search-home', const Size(303, 42),
      () => const MoaSearchField(hint: 'Search events, clubs, interests…', readOnly: true), fill: true);

  // Next Event Card on Home (H1 466:18758 / dark 466:18957).
  goldenBoth(
    'next-event-card',
    const Size(361, 227),
    () => MoaNextEventCard(
      poster: MemoryImage(File('test/goldens/fixtures/poster_hackathon.png').readAsBytesSync()),
      when: 'Sun 20 Dec · 09:00 · in 3 days',
      title: 'Build with AI: Gemini Hackathon',
      venue: 'Technopark Phase 3 · Gate 2',
      meta: 'Your ticket works offline',
      onViewTicket: _noop,
      onDirections: _noop,
    ),
    fill: true,
  );

  // Tab Bar, iOS, Home active (H1 466:18904 / dark 466:18969). Figma's export
  // has 16 px above the bar for its shadow.
  goldenBoth(
    'tab-bar-home',
    const Size(393, 116),
    () => MoaTabBar(
      current: MoaTab.home,
      onSelect: (_) {},
      debugShowHomeIndicator: true,
      platform: TargetPlatform.iOS,
    ),
    padding: const EdgeInsets.only(top: 16),
    fill: true,
  );

  // Tab Bar, Android, Home active (H1A 468:20293 / dark 468:20349).
  goldenBoth(
    'tab-bar-android-home',
    const Size(412, 134),
    () => MoaTabBar(
      current: MoaTab.home,
      onSelect: (_) {},
      debugShowHomeIndicator: true,
      platform: TargetPlatform.android,
    ),
    padding: const EdgeInsets.only(top: 16),
    fill: true,
  );

  test('every icon has path data', () {
    for (final icon in MoaIcons.values) {
      expect(MoaIcon.svgFor(icon), contains('<path'), reason: icon.name);
    }
  });
}
