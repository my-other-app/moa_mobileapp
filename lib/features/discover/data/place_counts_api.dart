import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/json_read.dart';

/// How many upcoming events a place has (capped at 1,000 by the server).
typedef PlaceCount = ({int upcoming, bool capped});

/// `GET /discover/places` (batch 22 D2): each listed city's upcoming events
/// within its own radius, by slug, and the online ones.
class PlaceCounts {
  const PlaceCounts({this.cities = const {}, this.online});

  final Map<String, PlaceCount> cities;
  final PlaceCount? online;

  static PlaceCounts parse(Object? body) {
    final o = jsonObject(body) ?? const <String, dynamic>{};
    PlaceCount? count(Object? n, Object? capped) {
      final v = jsonInt(n);
      return v == null || v < 0 ? null : (upcoming: v, capped: jsonBool(capped) ?? false);
    }

    return PlaceCounts(
      cities: {
        for (final p in jsonObjects(o['places']))
          if (jsonString(p['slug']) case final slug?)
            if (count(p['upcoming'], p['upcoming_capped']) case final c?) slug: c,
      },
      online: count(o['online'], o['online_capped']),
    );
  }
}

/// The place sheet's counts; empty (the sheet says what a row is instead)
/// from a server without them, or offline.
final placeCountsProvider = FutureProvider.autoDispose<PlaceCounts>((ref) async {
  final dio = ref.watch(dioProvider);
  try {
    final r = await dio.get<dynamic>('/discover/places');
    return PlaceCounts.parse(r.data);
  } on DioException {
    return const PlaceCounts();
  }
});
