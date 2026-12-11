import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/features/discover/domain/event_filters.dart';

/// What asking for an alert came to.
enum SavedSearchOutcome { saved, comingSoon }

final savedSearchApiProvider = Provider<SavedSearchApi>((ref) => SavedSearchApi(ref.watch(dioProvider)));

/// X5's "Notify me when one is posted": a saved search the server checks
/// new events against.
///
/// The backend is adding saved-search alerts (to be documented in
/// moa_be_wt/scale-clubs-v2 docs/scale/BATCH22.md or BATCH23.md). Until
/// they land the route answers 404 (or 405), which reads as "coming soon"
/// (the owner's call, 11 Dec). Check [path] and the body against those docs
/// when they arrive.
class SavedSearchApi {
  SavedSearchApi(this._dio);

  final Dio _dio;

  static const path = '/discover/saved-searches';

  Future<SavedSearchOutcome> create(EventFilters filters) async {
    try {
      await _dio.post(path, data: {'kind': 'events', 'filters': filters.toParams()});
      return SavedSearchOutcome.saved;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 404 || status == 405 || status == 501) return SavedSearchOutcome.comingSoon;
      rethrow;
    }
  }
}
