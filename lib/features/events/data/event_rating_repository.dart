import 'package:dio/dio.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Rating an event (E13): `POST /events/rate/{id} {rating, review?, tags?}`.
/// `tags` are "What stood out?" chips from the event's `rating_chips`
/// (backend batch 8, waits on deploy; at most 5). Ratings are anonymous to
/// clubs (batch 8 item 5): no `show_name` is sent, so the club never sees
/// the name.
class EventRatingRepository {
  EventRatingRepository(this._dio);

  final Dio _dio;

  static const maxTags = 5;

  Future<void> rate(int eventId, int rating, {String? review, List<String> tags = const []}) async {
    await _dio.post<dynamic>('/events/rate/$eventId', data: {
      'rating': rating,
      if (review != null && review.isNotEmpty) 'review': review,
      if (tags.isNotEmpty) 'tags': tags.take(maxTags).toList(),
    });
  }
}

final eventRatingRepositoryProvider =
    Provider<EventRatingRepository>((ref) => EventRatingRepository(ref.watch(dioProvider)));
