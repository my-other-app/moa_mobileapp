import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:finnet/core/cache/api_cache.dart';
import 'package:finnet/core/cache/api_cache_interceptor.dart';
import 'package:finnet/core/cache/cache_store.dart';
import 'package:finnet/features/profile/data/datasources/certificate_remote_datasource.dart';
import 'package:finnet/features/profile/domain/entities/certificate.dart';
import 'package:finnet/features/profile/presentation/providers/certificates_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Pages = Map<String, (List<Map<String, dynamic>>, bool)>;

/// `/events/list?is_registered=true&is_ended=..`, keyed `live:0`/`past:50`.
class _Server implements HttpClientAdapter {
  _Server(this.pages);

  final _Pages pages;
  final asked = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final q = options.queryParameters;
    final key = '${q['is_ended'] == true ? 'past' : 'live'}:${q['offset']}';
    asked.add(key);
    final page = pages[key];
    if (page == null) {
      throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
          error: const SocketException('offline'));
    }
    final (items, more) = page;
    return ResponseBody.fromString(
        jsonEncode({'items': items, 'next': more ? 'more' : null}), 200,
        headers: {
          'content-type': ['application/json'],
        });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _row(int id, {bool issued = true}) => {
      'id': id,
      'name': 'Talk $id',
      'event_datetime':
          DateTime.utc(2026, 1, 1).add(Duration(days: id)).toIso8601String(),
      'ticket_id': 'MOA-T$id',
      'is_attended': true,
      'has_certificate': issued,
    };

List<Map<String, dynamic>> _range(int from, int count, {bool issued = true}) =>
    [for (var i = from; i < from + count; i++) _row(i, issued: issued)];

void main() {
  late _Server server;
  late ApiCache cache;

  CertificateRemoteDataSourceImpl source(_Pages pages) {
    server = _Server(pages);
    cache = ApiCache(shared: MemoryCacheStore(), personal: MemoryCacheStore());
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = server
      ..interceptors.add(ApiCacheInterceptor(cache));
    return CertificateRemoteDataSourceImpl(dio, cache: cache);
  }

  group('RegistrationCursor', () {
    test('round-trips and starts at live:0 for anything else', () {
      expect(RegistrationCursor.parse('past:150').encode(), 'past:150');
      expect(RegistrationCursor.parse(null).encode(), 'live:0');
      expect(RegistrationCursor.parse('nope').encode(), 'live:0');
      expect(RegistrationCursor.parse('past:-1').encode(), 'live:0');
      expect(const RegistrationCursor(RegistrationPart.past, 0).nextPart(),
          isNull);
    });
  });

  group('certificatesPage', () {
    test('one page reads only what it needs, then says where to go on',
        () async {
      final page = await source({
        'live:0': (_range(900, 2), false),
        'past:0': (_range(0, 50), true),
        'past:50': (_range(50, 50), true),
      }).certificatesPage();

      // 2 live + 50 past >= 30 certificates: two reads, not ten.
      expect(server.asked, ['live:0', 'past:0']);
      expect(page.items, hasLength(52));
      expect(page.next, 'past:50');
    });

    test('goes on from the cursor and ends at the last page', () async {
      final page = await source({
        'past:50': (_range(50, 10), false),
      }).certificatesPage(cursor: 'past:50');

      expect(server.asked, ['past:50']);
      expect(page.items, hasLength(10));
      expect(page.next, isNull);
    });

    test('keeps reading past registrations with no certificate', () async {
      final page = await source({
        'live:0': (const [], false),
        'past:0': (_range(0, 50, issued: false), true),
        'past:50': (_range(50, 50, issued: false), true),
        'past:100': (_range(100, 5), false),
      }).certificatesPage();

      expect(page.items.map((c) => c.ticketId), contains('MOA-T100'));
      expect(page.next, isNull);
    });

    test('a later read failing keeps what was read and its cursor', () async {
      final page = await source({
        'live:0': (_range(900, 3), false),
        // past:0 fails
      }).certificatesPage();

      expect(page.items, hasLength(3));
      expect(page.next, 'past:0');
    });

    test('the first read failing is an error', () async {
      await expectLater(
          source({}).certificatesPage(), throwsA(isA<DioException>()));
    });

    test('the first page is saved for offline', () async {
      final s = source({
        'live:0': (_range(900, 1), false),
        'past:0': (_range(0, 40), false),
      });
      await s.certificatesPage();
      final saved = await s.savedFirstCertificatesPage();
      expect(saved!.items, hasLength(41));
    });
  });

  group('CertificatesPager', () {
    test('loads one page, then the rest only on loadAll', () async {
      final container = ProviderContainer(overrides: [
        certificateRemoteDataSourceProvider.overrideWithValue(source({
          'live:0': (const [], false),
          'past:0': (_range(0, 50), true),
          'past:50': (_range(50, 50), true),
          'past:100': (_range(100, 7), false),
        })),
      ]);
      addTearDown(container.dispose);

      final pager = container.read(certificatesPagedProvider.notifier);
      while (container.read(certificatesPagedProvider).isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(container.read(certificatesPagedProvider).items, hasLength(50));
      expect(container.read(certificatesPagedProvider).hasMore, isTrue);

      await pager.loadAll();
      final state = container.read(certificatesPagedProvider);
      expect(state.items, hasLength(107));
      expect(state.hasMore, isFalse);
    });

    test('shownCertificatesProvider filters and sorts, newest first',
        () async {
      final container = ProviderContainer(overrides: [
        certificateRemoteDataSourceProvider.overrideWithValue(source({
          'live:0': (_range(5, 1), false),
          'past:0': (_range(1, 3), false),
        })),
      ]);
      addTearDown(container.dispose);
      container.read(certificatesPagedProvider);
      while (container.read(certificatesPagedProvider).isLoading) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      List<String> shown() => container
          .read(shownCertificatesProvider(false))
          .map((Certificate c) => c.ticketId)
          .toList();
      expect(shown(), ['MOA-T5', 'MOA-T3', 'MOA-T2', 'MOA-T1']);
      container.read(certificateSearchProvider.notifier).state = 'talk 2';
      expect(shown(), ['MOA-T2']);
    });
  });

  test('certificatesNeedAll', () {
    expect(
        certificatesNeedAll(
            query: '', sort: CertificateSort.newest, pinnedOnly: false),
        isFalse);
    expect(
        certificatesNeedAll(
            query: ' x', sort: CertificateSort.newest, pinnedOnly: false),
        isTrue);
    expect(
        certificatesNeedAll(
            query: '', sort: CertificateSort.oldest, pinnedOnly: false),
        isTrue);
    expect(
        certificatesNeedAll(
            query: '', sort: CertificateSort.newest, pinnedOnly: true),
        isTrue);
  });
}
