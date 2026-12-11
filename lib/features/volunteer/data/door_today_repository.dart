import 'package:dio/dio.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// An event running today where the person is an approved volunteer at the
/// door (`GET /events/volunteer/door-today` item, batch 23).
class DoorTodayEvent {
  const DoorTodayEvent({
    required this.eventId,
    required this.name,
    this.slug,
    this.startsAt,
    this.endsAt,
    this.clubName,
  });

  final int eventId;
  final String name;
  final String? slug;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final String? clubName;

  static DoorTodayEvent? fromJson(Object? json) {
    final o = jsonObject(json);
    final id = jsonInt(o?['event_id']);
    final name = jsonString(o?['name'])?.trim();
    if (o == null || id == null || name == null || name.isEmpty) return null;
    final club = o['club'];
    return DoorTodayEvent(
      eventId: id,
      name: name,
      slug: jsonString(o['slug']),
      startsAt: jsonDate(o['starts_at'])?.toLocal(),
      endsAt: jsonDate(o['ends_at'])?.toLocal(),
      clubName: jsonString(jsonObject(club)?['name']) ?? jsonString(club),
    );
  }

  /// The answer's `items`; rows that can't be read are left out.
  static List<DoorTodayEvent> listFrom(Object? body) => [
        for (final row in jsonObjects(jsonObject(body)?['items'] ?? body))
          if (fromJson(row) case final e?) e,
      ];
}

class DoorTodayRepository {
  DoorTodayRepository(this._dio);
  final Dio _dio;

  /// Today's door events. Any failure (a server without the route, offline)
  /// is "none": Profile then simply has no Door mode row.
  Future<List<DoorTodayEvent>> today() async {
    try {
      final r = await _dio.get<dynamic>('/events/volunteer/door-today');
      return DoorTodayEvent.listFrom(r.data);
    } catch (_) {
      return const [];
    }
  }
}

final doorTodayRepositoryProvider = Provider<DoorTodayRepository>((ref) => DoorTodayRepository(ref.watch(dioProvider)));

/// Profile's Door mode row reads this once per visit.
final doorTodayProvider =
    FutureProvider.autoDispose<List<DoorTodayEvent>>((ref) => ref.watch(doorTodayRepositoryProvider).today());
