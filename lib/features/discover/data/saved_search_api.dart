import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/discover/domain/entities/discover_where.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';

/// What asking for an alert came to.
enum SavedSearchOutcome {
  saved,

  /// A server without saved searches (404/405/501).
  comingSoon,

  /// Neither a topic, an interest nor a place: nothing the server can match
  /// new events against (422 TOPIC_OR_PLACE_REQUIRED; checked here first).
  needsTopicOrPlace,

  /// The person keeps the most there may be (409 TOO_MANY_SAVED_SEARCHES).
  tooMany,
}

/// One saved search (`GET /saved-searches` items).
class SavedSearch {
  const SavedSearch({required this.id, this.q, this.place, this.lastNotifiedAt});

  final String id;
  final String? q;
  final String? place;
  final DateTime? lastNotifiedAt;
}

final savedSearchApiProvider = Provider<SavedSearchApi>((ref) => SavedSearchApi(ref.watch(dioProvider)));

/// X5's "Notify me when one is posted": a saved search the server checks
/// each newly published event against, alerting at most once a day
/// (batch 23: `GET`/`POST /saved-searches`, `DELETE /saved-searches/{id}`).
class SavedSearchApi {
  SavedSearchApi(this._dio);

  final Dio _dio;

  static const path = '/saved-searches';

  /// The body `POST /saved-searches` takes for [filters]; the place only
  /// when the list is near [where]'s point. Null when it would hold neither
  /// a topic, an interest nor a place.
  static Map<String, dynamic>? body(EventFilters filters, {DiscoverWhere? where}) {
    final f = filters.normalized();
    final at = f.isNear ? where?.point : null;
    if (f.topics.isEmpty && f.interest == null && at == null) return null;
    final city = where?.city?.trim() ?? '';
    return {
      if (f.q.isNotEmpty) 'q': f.q,
      if (f.topics.isNotEmpty) 'topics': f.topics,
      if (f.interest != null) 'interest': f.interest,
      if (f.category != null) 'category': f.category,
      if (f.when != null) 'when': f.when!.param,
      if (f.price != null) 'price': f.price!.param,
      if (f.format != null) 'type': f.format!.param,
      if (at != null) ...{
        'lat': at.lat,
        'lng': at.lng,
        if (f.radiusKm != null) 'radius_km': f.radiusKm,
        if (city.isNotEmpty) 'place': city.length > 80 ? city.substring(0, 80) : city,
      },
    };
  }

  Future<SavedSearchOutcome> create(EventFilters filters, {DiscoverWhere? where}) async {
    final data = body(filters, where: where);
    if (data == null) return SavedSearchOutcome.needsTopicOrPlace;
    try {
      await _dio.post<dynamic>(path, data: data);
      return SavedSearchOutcome.saved;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 405 || status == 501) return SavedSearchOutcome.comingSoon;
      if (status == 409) return SavedSearchOutcome.tooMany;
      if (status == 422 && '${e.response?.data}'.contains('TOPIC_OR_PLACE_REQUIRED')) {
        return SavedSearchOutcome.needsTopicOrPlace;
      }
      rethrow;
    }
  }

  /// The person's saved searches, newest first.
  Future<List<SavedSearch>> list() async {
    final r = await _dio.get<dynamic>(path);
    return [
      for (final o in jsonObjects(jsonObject(r.data)?['items']))
        if (jsonString(o['id']) case final id?)
          SavedSearch(
            id: id,
            q: jsonString(o['q']),
            place: jsonString(o['place']),
            lastNotifiedAt: jsonDate(o['last_notified_at']),
          ),
    ];
  }

  Future<void> delete(String id) => _dio.delete<dynamic>('$path/${Uri.encodeComponent(id)}');
}
