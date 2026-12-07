import 'package:finnet/core/utils/json_equals.dart';
import 'package:finnet/features/live/domain/live_room.dart';
import 'package:finnet/shared/widgets/selected_value_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _snapshot({int votes = 1, String poll = 'Best talk?'}) => {
      'event': {'id': 7, 'name': 'DevFest', 'status': 'live'},
      'poll': {'id': 'p1', 'prompt': poll, 'kind': 'choice'},
      'questions': [
        {'id': 'q1', 'text': 'When is lunch?', 'votes': votes},
      ],
      'updates': [
        {
          'id': 'u1',
          'text': 'Doors open',
          'created_at': '2026-11-28T09:00:00Z'
        },
      ],
      'qa': {'open': true},
    };

void main() {
  group('jsonEquals', () {
    test('maps, lists and values', () {
      expect(
          jsonEquals({
            'a': [
              1,
              {'b': 2}
            ]
          }, {
            'a': [
              1,
              {'b': 2}
            ]
          }),
          isTrue);
      expect(
          jsonEquals({
            'a': [1, 2]
          }, {
            'a': [2, 1]
          }),
          isFalse);
      expect(jsonEquals({'a': 1}, {'a': 1, 'b': null}), isFalse);
      expect(jsonEquals(null, null), isTrue);
      expect(jsonEquals('x', 'y'), isFalse);
    });
  });

  group('LiveRoom.sharingWith', () {
    test('a vote keeps the poll and the updates, and renews the questions', () {
      final first = LiveRoom.tryParse(_snapshot())!;
      final next = LiveRoom.tryParse(_snapshot(votes: 2))!.sharingWith(first);

      expect(identical(next.poll, first.poll), isTrue);
      expect(identical(next.updates, first.updates), isTrue);
      expect(identical(next.questions, first.questions), isFalse);
      expect(next.questions.single.votes, 2);
    });

    test('a changed poll is the new one', () {
      final first = LiveRoom.tryParse(_snapshot())!;
      final next =
          LiveRoom.tryParse(_snapshot(poll: 'Best food?'))!.sharingWith(first);
      expect(identical(next.poll, first.poll), isFalse);
      expect(next.poll!.prompt, 'Best food?');
    });

    test('nothing to share with: itself', () {
      final room = LiveRoom.tryParse(_snapshot())!;
      expect(identical(room.sharingWith(null), room), isTrue);
    });
  });

  testWidgets('SelectedValueBuilder rebuilds only when its part changes',
      (tester) async {
    final source = ValueNotifier<(int, int)>((0, 0));
    addTearDown(source.dispose);
    var builds = 0;
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: SelectedValueBuilder<(int, int), int>(
        listenable: source,
        select: (v) => v.$1,
        builder: (_, part) {
          builds++;
          return Text('$part');
        },
      ),
    ));
    expect(builds, 1);

    source.value = (0, 5); // another part moved
    await tester.pump();
    expect(builds, 1);

    source.value = (3, 5);
    await tester.pump();
    expect(builds, 2);
    expect(find.text('3'), findsOneWidget);
  });
}
