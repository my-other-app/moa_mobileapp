import 'package:finnet/features/profile/domain/entities/profile_entity.dart';
import 'package:finnet/features/profile/domain/search/organization_search.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/profile/presentation/widgets/organization_search_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _orgs = [
  Organization(id: 1, name: 'CET Trivandrum'),
  Organization(id: 2, name: 'GEC Thrissur'),
  Organization(id: 3, name: 'Model Engineering College'),
  Organization(id: 4, name: 'Government Engineering College Thrissur'),
];

/// Counts searches, answering from an index.
class _Counting implements OrganizationSearch {
  final asked = <String>[];
  final _index = OrgIndex(_orgs);

  @override
  Future<List<Organization>> search(String query, {int limit = 30}) async {
    asked.add(query);
    return _index.search(query, limit: limit);
  }
}

void main() {
  group('OrgIndex', () {
    final index = OrgIndex(_orgs);
    List<int> ids(String q, {int limit = 30}) =>
        index.search(q, limit: limit).map((o) => o.id).toList();

    test('an empty query gives the first [limit]', () {
      expect(ids('', limit: 2), [1, 2]);
    });

    test('case-blind; names starting with it first, then a word, then any',
        () {
      expect(ids('thrissur'), [2, 4]);
      expect(ids('gov'), [4]);
      expect(ids('eng'), [3, 4]);
      expect(ids('c'), [1, 3, 4, 2]);
    });

    test('caps at limit', () {
      expect(ids('e', limit: 2), hasLength(2));
    });

    test('no match is empty', () {
      expect(ids('zzz'), isEmpty);
    });
  });

  testWidgets('the sheet searches once per typing pause and returns the pick',
      (tester) async {
    final search = _Counting();
    Organization? picked;
    await tester.pumpWidget(ProviderScope(
      overrides: [organizationSearchProvider.overrideWithValue(search)],
      child: MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                picked = await showOrganizationSearchSheet(context),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(search.asked, ['']);

    final field = find.byKey(OrganizationSearchSheet.fieldKey);
    await tester.enterText(field, 'g');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.enterText(field, 'gec');
    await tester.pump(const Duration(milliseconds: 100));
    // Still typing: nothing asked.
    expect(search.asked, ['']);
    await tester.pump(OrganizationSearchSheet.debounce);
    await tester.pumpAndSettle();
    expect(search.asked, ['', 'gec']);
    expect(find.text('CET Trivandrum'), findsNothing);

    await tester.tap(find.text('GEC Thrissur'));
    await tester.pumpAndSettle();
    expect(picked?.id, 2);
  });
}
