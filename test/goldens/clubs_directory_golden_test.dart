// Clubs directory (Figma X8 524:21434, dark 524:21639), 393x868, with
// Figma's copy. Club logos are data (masked); the status bar is system.
@Tags(['golden'])
library;

import 'dart:convert';

import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_chip.dart';
import 'package:finnet/core/design/widgets/moa_discover.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

final ImageProvider _logo = MemoryImage(base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGBgAAAABQABpfZFQAAAAABJRU5ErkJggg=='));

Widget clubsDirectory() => Builder(builder: (context) {
      MoaClubRow row(String name, String meta, {bool logo = false, bool following = false}) => MoaClubRow(
            name: name,
            meta: meta,
            logo: logo ? _logo : null,
            following: following,
            onFollow: _noop,
          );
      return SizedBox(
        width: 393,
        height: 868,
        child: Stack(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 54), // iOS status bar (system; masked)
            const MoaAppBar(title: 'Clubs', onBack: _noop, balanced: false),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MoaSearchField(hint: 'Search 42 clubs', controller: TextEditingController(), debugFocused: false),
            ),
            const SizedBox(height: 16),
            const MoaRail(height: 38, gap: 8, children: [
              MoaChip(label: 'All', selected: true, onTap: _noop),
              MoaChip(label: 'Your college', onTap: _noop),
              MoaChip(label: 'Tech', onTap: _noop),
              MoaChip(label: 'Cultural', onTap: _noop),
              MoaChip(label: 'Entrepreneurship', onTap: _noop),
            ]),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                MoaRowGroup(label: 'AT CET · 9 CLUBS', rows: [
                  row('IEDC CET', 'Startups · 212 followers', logo: true, following: true),
                  row('Tinkerhub CET', 'Development · 184 followers', logo: true, following: true),
                  row('IEEE CET', 'Deep Tech · 340 followers'),
                  row('Robocet', 'Robotics · 128 followers'),
                  row('Dhwani CET', 'Cultural · 410 followers'),
                ]),
                const SizedBox(height: 16),
                MoaRowGroup(label: 'AROUND TRIVANDRUM', rows: [
                  row('GDG Cloud Trivandrum', 'Development · 1.2k followers'),
                  row('Kochi Devs Collective', 'Development · 860 followers'),
                ]),
              ]),
            ),
          ]),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: MoaTabBar(
              current: MoaTab.explore,
              onSelect: (_) {},
              debugShowHomeIndicator: true,
              platform: TargetPlatform.iOS,
            ),
          ),
        ]),
      );
    });

void main() {
  goldenBoth('screen-X8-clubs', const Size(393, 868), clubsDirectory, fill: true);
}
