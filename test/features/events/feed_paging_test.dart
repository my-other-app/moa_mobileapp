import 'package:finnet/features/events/presentation/utils/saved_feed.dart';
import 'package:flutter_test/flutter_test.dart';

List<Map<String, dynamic>> _rows(int from, int count) => [
      for (var i = from; i < from + count; i++) {'id': i}
    ];

void main() {
  const url =
      '/events/list?is_registered=true&is_ended=false&offset=0&limit=10';

  test("the server's next decides: no empty read after a full last page", () {
    final paging = FeedPaging();
    expect(paging.first({'items': _rows(0, 10), 'next': null}), hasLength(10));
    expect(paging.hasMore, isFalse);

    paging.first({'items': _rows(0, 10), 'next': '/events/list?offset=10'});
    expect(paging.hasMore, isTrue);
  });

  test('offset paging: the next page starts where the last ended', () {
    final paging = FeedPaging();
    paging.first({'items': _rows(0, 10), 'next': 'x'});
    expect(paging.nextPage(url).queryParameters, containsPair('offset', '10'));
    paging.next({'items': _rows(10, 10), 'next': 'x'});
    final q = paging.nextPage(url).queryParameters;
    expect(q['offset'], '20');
    expect(q['is_registered'], 'true');
    expect(q['limit'], '10');
  });

  test('a cursor from the server is followed with after=, not offset', () {
    final paging = FeedPaging();
    paging.first({'items': _rows(0, 10), 'next_cursor': 'abc'});
    final q = paging.nextPage(url).queryParameters;
    expect(q['after'], 'abc');
    expect(q.containsKey('offset'), isFalse);

    paging.next({'items': _rows(10, 3), 'next_cursor': null});
    expect(paging.hasMore, isFalse);
  });

  test('a row shown already is not shown again', () {
    final paging = FeedPaging();
    paging.first({'items': _rows(0, 10), 'next': 'x'});
    // A registration added meanwhile shifted the page by one.
    final more = paging.next({'items': _rows(9, 10), 'next': 'x'});
    expect(more.map((r) => r['id']), [for (var i = 10; i < 19; i++) i]);
  });

  test('without next or a cursor: a full page means more', () {
    final paging = FeedPaging();
    paging.first({'items': _rows(0, 10)});
    expect(paging.hasMore, isTrue);
    paging.next({'items': _rows(10, 4)});
    expect(paging.hasMore, isFalse);
  });
}
