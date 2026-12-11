// Search while typing (Figma X2 522:19612, dark 522:19748), 393x852, with
// Figma's copy. Posters are data and the status and gesture bars are
// system (masked).
@Tags(['golden'])
library;

import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_event.dart';
import 'package:finnet/core/design/widgets/moa_search_field.dart';
import 'package:finnet/features/discover/presentation/redesign/find_events_view.dart';
import 'package:finnet/features/discover/presentation/redesign/no_results_view.dart';
import 'package:finnet/features/discover/presentation/redesign/typeahead_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget typeahead() => Builder(builder: (context) {
      final c = context.moa;
      MoaEventRow row(String club, String title, String date, String place, String price) => MoaEventRow(
            thumb: ColoredBox(color: c.sunken),
            club: club,
            title: title,
            date: date,
            place: place,
            price: price,
            saved: false,
            onSave: _noop,
          );
      TypeaheadSuggestion s(String text, String kind) =>
          TypeaheadSuggestion(text: text, query: 'hack', kind: kind, onTap: _noop);
      return SizedBox(
        width: 393,
        height: 852,
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 54 + 8, 16, 0),
          children: [
            TypeaheadSearchRow(
              onCancel: _noop,
              search: MoaSearchField(controller: TextEditingController(text: 'hack'), debugFocused: true),
            ),
            const SizedBox(height: 20),
            s('hackathon', '14 events'),
            s('hackathons this weekend', '5 events'),
            s('hacker house CET', 'Club'),
            s('Gemini hackathon', 'Event'),
            const SizedBox(height: 20),
            const DiscoverKicker('TOP EVENTS'),
            const SizedBox(height: 16),
            ...moaRowsWithDividers(context, [
              row('Tinkerhub CET', 'Oasis Hackathon 6.0', 'Fri 11 Dec · 10:00', 'Tinkerspace Kochi', '₹499'),
              row('GDG Cloud Trivandrum', 'Build with AI — 24h Hackathon', 'Sat 12 Dec · 09:00',
                  'Technopark Phase 3', 'FREE'),
            ]),
            const SizedBox(height: 20),
            const DiscoverKicker('CLUBS'),
            const SizedBox(height: 12),
            const MoaClubRow(name: 'Hacker House CET', meta: 'Club · 96 followers', onFollow: _noop, vertical: 0),
          ],
        ),
      );
    });

void main() {
  goldenBoth('screen-X2-typeahead', const Size(393, 852), typeahead, fill: true);
}
