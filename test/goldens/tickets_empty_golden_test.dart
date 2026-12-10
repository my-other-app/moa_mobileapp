// My tickets, empty (Figma T2 546:23602, dark 546:23691), 393x852, with
// Figma's copy. Status bar and home indicator are system (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/events/presentation/redesign/tickets_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

Widget ticketsEmpty() => SizedBox(
      width: 393,
      height: 852,
      child: Stack(children: [
        Column(children: [
          const SizedBox(height: 54), // iOS status bar (system; masked)
          Expanded(
            child: TicketsView(
              physics: const NeverScrollableScrollPhysics(),
              tab: 0,
              onTab: (_) {},
              content: [
                TicketsEmptyView(savedCount: 4, onExplore: () {}, onSaved: () {}),
              ],
            ),
          ),
        ]),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: MoaTabBar(
            current: MoaTab.tickets,
            onSelect: (_) {},
            debugShowHomeIndicator: true,
            platform: TargetPlatform.iOS,
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-T2-tickets-empty', const Size(393, 852), ticketsEmpty, fill: true);
}
