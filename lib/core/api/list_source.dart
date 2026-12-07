import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:finnet/core/api/api_helper.dart';

/// The data layer's read of a list (events, clubs, a search): what list
/// screens call instead of [APIService] directly, so they can be given
/// another source in a test and the transport can change in one place.
class ListSource {
  const ListSource();

  /// `GET` [path] with [query]: the answer's body.
  Future<Object?> get(String path, {Map<String, dynamic>? query}) async {
    final res =
        await APIService.instance.request(path, DioMethod.get, param: query);
    return res.data;
  }

  /// The copy saved on this phone first (when there is one), then the
  /// server's ([APIService.getSavedThenFresh]).
  Future<void> savedThenFresh(
    String path, {
    Map<String, dynamic>? query,
    CachePolicy policy = CachePolicy.shared,
    required void Function(dynamic data, {required bool fresh}) onData,
  }) =>
      APIService.instance.getSavedThenFresh(path,
          param: query, policy: policy, onData: onData);
}

final listSourceProvider = Provider<ListSource>((ref) => const ListSource());
