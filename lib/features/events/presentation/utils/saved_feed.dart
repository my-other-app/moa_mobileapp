import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/core/api/api_helper.dart' show CachePolicy, APIService;
import 'package:finnet/core/api/list_source.dart';
import 'package:finnet/core/network/network_status.dart';
import 'package:finnet/features/events/presentation/utils/event_errors.dart';

/// The `items` of a paginated answer, or nothing when the body is not one.
///
/// `res.data['items'] ?? []` threw on an answer that was a list, a string or
/// null -- a red screen for an unexpected body rather than an empty feed.
List<dynamic> feedItems(Object? body) {
  final items = body is Map ? body['items'] : null;
  return items is List ? List<dynamic>.of(items) : const [];
}

/// Where an event feed's next page starts, and which rows it has shown.
///
/// * The server says whether there is a next page (`next`, from its
///   limit+1 read): no empty request after a last page that was full.
///   An answer without `next` falls back to "a full page means more".
/// * A server that pages by cursor (`next_cursor`, as `/discover/events`
///   does) is followed by `after=`; `/events/list` will, once it has keyset
///   paging (docs/app-scale/BACKEND_NEEDS.md), with no change here.
///   Until then, by offset.
/// * A row already shown is not shown again (offset pages shift when a
///   registration is added while scrolling).
class FeedPaging {
  FeedPaging({this.pageSize = SavedFirstPageFeed.pageSize});

  final int pageSize;
  int _offset = 0;
  String? _after;
  bool hasMore = true;
  final _seen = <Object>{};

  /// The query of the next page, to add to the feed's address.
  Map<String, String> get nextQuery => _after != null
      ? {'after': _after!, 'limit': '$pageSize'}
      : {'offset': '${_offset + pageSize}', 'limit': '$pageSize'};

  /// [url] with the next page's query in place of its own paging, keeping
  /// the order of its parameters.
  Uri nextPage(String url) {
    final uri = Uri.parse(url);
    final paging = nextQuery;
    final query = <String, String>{
      for (final e in uri.queryParameters.entries)
        if (e.key != 'offset' && e.key != 'after')
          e.key: paging[e.key] ?? e.value
        else if (paging.containsKey(e.key))
          e.key: paging[e.key]!,
    };
    for (final e in paging.entries) {
      query.putIfAbsent(e.key, () => e.value);
    }
    return uri.replace(queryParameters: query);
  }

  /// The first page came: start again from it. Returns its rows.
  List<dynamic> first(Object? body) {
    _offset = 0;
    _after = null;
    _seen.clear();
    return _take(body);
  }

  /// A later page came. Returns its rows not shown before.
  List<dynamic> next(Object? body) {
    if (_after == null) _offset += pageSize;
    return _take(body);
  }

  List<dynamic> _take(Object? body) {
    final items = feedItems(body);
    final map = body is Map ? body : const {};
    if (map.containsKey('next_cursor')) {
      final cursor = map['next_cursor'];
      _after = cursor is String && cursor.isNotEmpty ? cursor : null;
      hasMore = _after != null && items.isNotEmpty;
    } else if (map.containsKey('next')) {
      final next = map['next'];
      hasMore = next is String && next.isNotEmpty && items.isNotEmpty;
    } else {
      hasMore = items.length >= pageSize;
    }
    final fresh = <dynamic>[];
    for (final item in items) {
      final key = _keyOf(item);
      if (key == null || _seen.add(key)) fresh.add(item);
    }
    return fresh;
  }

  static Object? _keyOf(Object? item) =>
      item is Map ? (item['ticket_id'] ?? item['id']) : null;
}

/// The paging every event feed shares (for you, following, upcoming, past).
///
/// The first page comes from the saved copy at once, then from the network
/// ([APIService.getSavedThenFresh]); later pages only from the network, and
/// not while the first page is being refreshed -- a fresh first page would
/// otherwise replace pages already appended under it.
///
/// A screen gives the address of a page ([feedPage]), whose answer it is
/// ([feedPolicy]), and the words for a failure ([feedErrorFallback]); it
/// calls [fetchFirstPage] in `initState` and on pull-to-refresh, and hands
/// its scroll notifications to [onFeedScroll]. The first page is read again
/// by itself each time the app comes back online ([feedNetworkStatus]).
mixin SavedFirstPageFeed<W extends StatefulWidget> on State<W> {
  static const pageSize = 10;

  /// Whose coming back online reads the first page again; the app's own
  /// unless a test gives another.
  NetworkStatus get feedNetworkStatus => NetworkStatus.instance;

  ValueListenable<int>? _backOnline;

  void _onBackOnline() {
    if (mounted) fetchFirstPage();
  }

  @override
  void initState() {
    super.initState();
    _backOnline = feedNetworkStatus.backOnline..addListener(_onBackOnline);
  }

  @override
  void dispose() {
    _backOnline?.removeListener(_onBackOnline);
    super.dispose();
  }

  final List<dynamic> events = [];
  bool isLoading = true;
  bool isLoadingMore = false;
  bool hasMore = true;
  String? errorMessage;

  final _paging = FeedPaging();

  /// Where the pages come from: the data layer's [ListSource].
  ListSource get _source =>
      ProviderScope.containerOf(context, listen: false).read(listSourceProvider);
  bool _refreshingFirstPage = false;

  /// The address of the page starting at [offset], query included.
  String feedPage(int offset);

  /// Shared for what is the same for everyone; personal for the person's
  /// own registrations.
  CachePolicy get feedPolicy;

  /// What a failure with nothing saved to show says.
  String get feedErrorFallback;

  /// The first page has arrived: [fresh] from the server, or else the copy
  /// saved on the phone. Nothing by default.
  void onFirstPage(List<dynamic> items, {required bool fresh}) {}

  /// Load (or reload) the first page. The list on screen stays while it
  /// reloads; the shimmer shows only when there is nothing to show.
  Future<void> fetchFirstPage() async {
    if (_refreshingFirstPage) return;
    _refreshingFirstPage = true;
    setState(() {
      isLoading = events.isEmpty;
      errorMessage = null;
    });
    try {
      await _source.savedThenFresh(
        feedPage(0),
        policy: feedPolicy,
        onData: (data, {required fresh}) {
          if (!mounted) return;
          final items = _paging.first(data);
          setState(() {
            events
              ..clear()
              ..addAll(items);
            hasMore = _paging.hasMore;
            isLoading = false;
          });
          onFirstPage(items, fresh: fresh);
        },
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = readableError(e, fallback: feedErrorFallback);
          isLoading = false;
        });
      }
    } finally {
      _refreshingFirstPage = false;
    }
  }

  /// Append the next page.
  Future<void> loadMore() async {
    if (isLoadingMore || _refreshingFirstPage || !hasMore) return;
    setState(() => isLoadingMore = true);
    try {
      final body = await _source.get(_paging.nextPage(feedPage(0)).toString());
      if (!mounted) return;
      final items = _paging.next(body);
      setState(() {
        events.addAll(items);
        hasMore = _paging.hasMore;
        isLoadingMore = false;
      });
    } catch (e) {
      if (mounted) setState(() => isLoadingMore = false);
    }
  }

  /// Load the next page near the end of the list.
  bool onFeedScroll(ScrollNotification notification) {
    if (notification is ScrollEndNotification) {
      final metrics = notification.metrics;
      if (metrics.pixels >= metrics.maxScrollExtent - 200 && !isLoading) {
        loadMore();
      }
    }
    return false; // Don't consume the notification
  }
}
