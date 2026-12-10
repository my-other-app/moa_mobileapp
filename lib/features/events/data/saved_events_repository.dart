import 'package:dio/dio.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One saved event as `GET /user/saved-events` lists it.
class SavedEvent {
  const SavedEvent({
    required this.id,
    required this.name,
    this.slug,
    this.startsAt,
    this.durationHours,
    this.poster,
    this.locationName,
    this.isOnline = false,
    this.hasFee = false,
    this.status,
    this.clubName,
    this.clubSlug,
    this.savedAt,
  });

  final int id;
  final String name;
  final String? slug;
  final DateTime? startsAt;
  final double? durationHours;
  final String? poster;
  final String? locationName;
  final bool isOnline;
  final bool hasFee;
  final String? status;
  final String? clubName;
  final String? clubSlug;
  final DateTime? savedAt;

  static SavedEvent? fromJson(Object? json) {
    final row = jsonObject(json);
    final event = jsonObject(row?['event']);
    final id = jsonInt(event?['id']);
    if (event == null || id == null) return null;
    final club = jsonObject(event['club']);
    return SavedEvent(
      id: id,
      name: jsonString(event['name']) ?? '',
      slug: jsonString(event['slug']),
      startsAt: jsonDate(event['event_datetime'])?.toLocal(),
      durationHours: jsonDouble(event['duration']),
      poster: jsonString(event['poster']),
      locationName: jsonString(event['location_name']),
      isOnline: jsonBool(event['is_online']) ?? false,
      hasFee: jsonBool(event['has_fee']) ?? false,
      status: jsonString(event['status']),
      clubName: jsonString(club?['name']),
      clubSlug: jsonString(club?['slug']),
      savedAt: jsonDate(row?['saved_at'])?.toLocal(),
    );
  }
}

/// A page of saved events; [next] is the keyset cursor (null at the end).
class SavedEventsPage {
  const SavedEventsPage(this.items, this.next);
  final List<SavedEvent> items;
  final String? next;
}

/// The server answered "no such route": a build from before batch 4 item 6.
class SavedEventsUnsupported implements Exception {
  const SavedEventsUnsupported();
}

/// Saved events (backend batch 4 item 6; waits on deploy). Every call maps a
/// 404/405 from a server without the routes to [SavedEventsUnsupported] (the
/// list and the ids) or `false` (save/unsave), so the app hides the bookmark.
class SavedEventsRepository {
  SavedEventsRepository(this._dio);

  final Dio _dio;

  static const pageSize = 20;
  static const idsMax = 100;

  static bool _missing(Object e) {
    final status = statusCodeOf(e);
    if (status == 405) return true;
    // A real 404 on PUT names the event (gone or a draft) with an error code;
    // a server without the route answers FastAPI's bare "Not Found".
    return status == 404 && errorCodeOf(e) == null;
  }

  /// `PUT /events/{id}/save`. True when saved; false on a server without it.
  /// Throws on other errors (422 TOO_MANY_SAVED, 404 gone).
  Future<bool> save(int eventId) async {
    try {
      await _dio.put<dynamic>('/events/$eventId/save');
      return true;
    } catch (e) {
      if (_missing(e)) return false;
      rethrow;
    }
  }

  /// `DELETE /events/{id}/save` (idempotent). False on a server without it.
  Future<bool> unsave(int eventId) async {
    try {
      await _dio.delete<dynamic>('/events/$eventId/save');
      return true;
    } catch (e) {
      if (_missing(e)) return false;
      rethrow;
    }
  }

  /// `GET /user/saved-events?after&limit`, newest first.
  Future<SavedEventsPage> page({String? after, int limit = pageSize}) async {
    try {
      final res = await _dio.get<dynamic>('/user/saved-events',
          queryParameters: {'limit': limit, if (after != null) 'after': after});
      final body = jsonObject(res.data);
      return SavedEventsPage(
        [
          for (final row in jsonObjects(body?['items']))
            if (SavedEvent.fromJson(row) case final e?) e,
        ],
        jsonString(body?['next']),
      );
    } catch (e) {
      if (_missing(e)) throw const SavedEventsUnsupported();
      rethrow;
    }
  }

  /// `GET /user/saved-events/ids?event_ids=…`: which of [eventIds] are saved
  /// (asked 100 at a time). Null on a server without the route.
  Future<Set<int>?> savedAmong(Iterable<int> eventIds) async {
    final ids = eventIds.toSet().toList();
    final saved = <int>{};
    try {
      for (var i = 0; i < ids.length; i += idsMax) {
        final chunk = ids.skip(i).take(idsMax).toList();
        final res = await _dio.get<dynamic>('/user/saved-events/ids',
            // `event_ids` repeats (FastAPI list[int]): ?event_ids=1&event_ids=2.
            queryParameters: {'event_ids': chunk},
            options: Options(listFormat: ListFormat.multi));
        final list = jsonObject(res.data)?['saved'];
        if (list is List) {
          for (final v in list) {
            if (jsonInt(v) case final id?) saved.add(id);
          }
        }
      }
      return saved;
    } catch (e) {
      if (_missing(e)) return null;
      rethrow;
    }
  }
}

final savedEventsRepositoryProvider =
    Provider<SavedEventsRepository>((ref) => SavedEventsRepository(ref.watch(dioProvider)));

/// Whether one event is saved; null when the server has no saved events (the
/// bookmark hides) or the person is signed out.
final eventSavedProvider = FutureProvider.autoDispose.family<bool?, int>((ref, eventId) async {
  try {
    final saved = await ref.watch(savedEventsRepositoryProvider).savedAmong([eventId]);
    return saved?.contains(eventId);
  } catch (_) {
    return null;
  }
});

/// How many events are saved, for T2's "See N saved events": the count when
/// the first page holds them all; null when there are more (or the server
/// has no saved events, or it failed): "See your saved events". 0 hides it.
final savedEventsCountProvider = FutureProvider.autoDispose<int?>((ref) async {
  try {
    final page = await ref.watch(savedEventsRepositoryProvider).page();
    return page.next == null ? page.items.length : null;
  } on SavedEventsUnsupported {
    return 0;
  } catch (_) {
    return null;
  }
});

/// What the lists know about which events are saved: [known] by id, and
/// whether the server has saved events at all ([supported]).
class SavedIdsState {
  const SavedIdsState({this.known = const {}, this.supported = true});

  final Map<int, bool> known;
  final bool supported;

  SavedIdsState copyWith({Map<int, bool>? known, bool? supported}) =>
      SavedIdsState(known: known ?? this.known, supported: supported ?? this.supported);
}

/// The saved marks for event rows (Explore, Find events): unknown ids are
/// asked for in one call per batch (`/user/saved-events/ids`); a toggle
/// shows at once and goes back if the server refuses.
class SavedIdsNotifier extends StateNotifier<SavedIdsState> {
  SavedIdsNotifier(this._repository, {required this.signedIn}) : super(const SavedIdsState());

  final SavedEventsRepository _repository;
  final bool signedIn;
  final _asking = <int>{};

  Future<void> ensure(Iterable<int> ids) async {
    if (!signedIn || !state.supported) return;
    final want = [
      for (final id in ids.toSet())
        if (!state.known.containsKey(id) && !_asking.contains(id)) id,
    ];
    if (want.isEmpty) return;
    _asking.addAll(want);
    try {
      final saved = await _repository.savedAmong(want);
      if (!mounted) return;
      if (saved == null) {
        state = state.copyWith(supported: false);
      } else {
        state = state.copyWith(known: {...state.known, for (final id in want) id: saved.contains(id)});
      }
    } catch (_) {
      // Unknown stays unknown: the bookmark shows unsaved.
    } finally {
      _asking.removeAll(want);
    }
  }

  /// Saves or unsaves [id]. Throws when the server refuses (the mark goes
  /// back first).
  Future<void> toggle(int id) async {
    final was = state.known[id] ?? false;
    state = state.copyWith(known: {...state.known, id: !was});
    try {
      final ok = was ? await _repository.unsave(id) : await _repository.save(id);
      if (!ok && mounted) state = state.copyWith(supported: false);
    } catch (_) {
      if (mounted) state = state.copyWith(known: {...state.known, id: was});
      rethrow;
    }
  }
}

final savedEventIdsProvider = StateNotifierProvider.autoDispose<SavedIdsNotifier, SavedIdsState>((ref) =>
    SavedIdsNotifier(ref.watch(savedEventsRepositoryProvider), signedIn: ref.watch(isAuthenticatedProvider)));
