// Location sheet (Figma X9 522:20604, dark 522:20715), 393x852, with
// Figma's copy. Explore behind the scrim is masked (another screen); the
// gesture bar is system.
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_sheet.dart';
import 'package:finnet/features/discover/presentation/redesign/location_sheet_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

LocationOptionData _o(MoaIcons icon, String title, String detail, {bool selected = false}) =>
    (key: null, icon: icon, title: title, detail: detail, selected: selected, onTap: _noop);

Widget locationSheet() => SizedBox(
      width: 393,
      height: 852,
      child: Stack(children: [
        const Positioned.fill(child: ColoredBox(color: moaSheetScrim)),
        Positioned(
          left: 0,
          right: 0,
          top: 184,
          bottom: 0,
          child: LocationSheetView(
            bottomInset: 34,
            onCurrent: _noop,
            onDone: _noop,
            options: [
              _o(MoaIcons.graduationCap, 'Near CET · Trivandrum', 'Your college · 18 events', selected: true),
              _o(MoaIcons.mapPin, 'Trivandrum city', '42 events this month'),
              _o(MoaIcons.mapPin, 'Kochi', '57 events this month'),
              _o(MoaIcons.mapPin, 'Kozhikode', '23 events this month'),
              _o(MoaIcons.globe, 'Everywhere in Kerala', '160+ events'),
              _o(MoaIcons.video, 'Online only', '31 events'),
            ],
          ),
        ),
      ]),
    );

void main() {
  goldenBoth('screen-X9-location', const Size(393, 852), locationSheet, fill: true);
}
