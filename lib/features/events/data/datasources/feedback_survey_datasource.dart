import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/json_read.dart';

final feedbackSurveyDataSourceProvider =
    Provider<FeedbackSurveyDataSource>((ref) {
  return FeedbackSurveyDataSource(ref.watch(dioProvider));
});

/// One question of the organisers' survey. [single] and [multi] (E16's
/// choice cards) wait on backend batch 8's native-form kinds; today's server
/// sends rating, nps and text.
enum SurveyKind { rating, nps, text, single, multi }

/// One answer of a choice question.
class SurveyOption {
  final String key;
  final String label;
  final String? note;

  const SurveyOption({required this.key, required this.label, this.note});
}

class SurveyQuestion {
  final String key;
  final SurveyKind kind;
  final String label;

  /// Choice questions' answers.
  final List<SurveyOption> options;

  /// Words a text question offers to add (E17's "+ Wi-Fi" chips).
  final List<String> suggestions;

  const SurveyQuestion({
    required this.key,
    required this.kind,
    required this.label,
    this.options = const [],
    this.suggestions = const [],
  });

  bool get isChoice => kind == SurveyKind.single || kind == SurveyKind.multi;
}

/// The survey a guest's link opens (`PublicSurvey`).
class FeedbackSurvey {
  final String eventName;
  final String clubName;
  final String firstName;
  final List<SurveyQuestion> questions;

  /// They answered it already.
  final bool submitted;

  /// The guest may send without their name (E17's switch). Waits on
  /// backend batch 8; false until the server says so.
  final bool anonymousAllowed;

  const FeedbackSurvey({
    this.eventName = '',
    this.clubName = '',
    this.firstName = '',
    this.questions = const [],
    this.submitted = false,
    this.anonymousAllowed = false,
  });

  /// The longest text answer the server keeps.
  static const textLimit = 1000;

  factory FeedbackSurvey.fromJson(Map<String, dynamic> json) => FeedbackSurvey(
        eventName: jsonText(json['event_name']),
        clubName: jsonText(json['club_name']),
        firstName: jsonText(json['first_name']),
        submitted: jsonBool(json['submitted']) ?? false,
        anonymousAllowed: jsonBool(json['anonymous_allowed']) ?? false,
        questions: [
          for (final q in jsonObjects(json['questions']))
            if ((
              jsonString(q['key']),
              switch (jsonString(q['kind'])) {
                'rating' => SurveyKind.rating,
                'nps' => SurveyKind.nps,
                'text' => SurveyKind.text,
                'single' => SurveyKind.single,
                'multi' => SurveyKind.multi,
                _ => null,
              },
            )
                case (final String key, final SurveyKind kind))
              if (_options(q) case final options
                  when (kind != SurveyKind.single && kind != SurveyKind.multi) ||
                      options.isNotEmpty)
                SurveyQuestion(
                  key: key,
                  kind: kind,
                  label: jsonText(q['label'], key),
                  options: options,
                  suggestions: [
                    if (q['suggestions'] case final List<dynamic> words)
                      for (final w in words)
                        if (w is String && w.trim().isNotEmpty) w.trim(),
                  ],
                ),
        ],
      );
}

List<SurveyOption> _options(Map<String, dynamic> q) => [
      for (final o in jsonObjects(q['options']))
        if (jsonString(o['key']) case final String key)
          SurveyOption(
            key: key,
            label: jsonText(o['label'], key),
            note: jsonString(o['note']),
          ),
    ];

/// The feedback survey, for the guest its link was sent to (moa_backend
/// `app/api/live/router.py`): `GET` and `POST
/// /events/{id}/feedback/{registration_id}?k=…`. The key in the link is the
/// proof; no account is needed, so no token is sent.
class FeedbackSurveyDataSource {
  FeedbackSurveyDataSource(this._dio);

  final Dio _dio;

  static String _path(int eventId, String registrationId) =>
      '/events/$eventId/feedback/${Uri.encodeComponent(registrationId)}';

  static Options get _anonymous => Options(extra: {'skipAuth': true});

  Future<FeedbackSurvey> fetch(
      int eventId, String registrationId, String key) async {
    final response = await _dio.get<dynamic>(
      _path(eventId, registrationId),
      queryParameters: {'k': key},
      options: _anonymous,
    );
    return FeedbackSurvey.fromJson(
        jsonObject(response.data) ?? const <String, dynamic>{});
  }

  Future<void> submit(int eventId, String registrationId, String key,
      Map<String, Object> answers,
      {bool anonymous = false}) async {
    await _dio.post<dynamic>(
      _path(eventId, registrationId),
      queryParameters: {'k': key},
      data: {'answers': answers, if (anonymous) 'anonymous': true},
      options: _anonymous,
    );
  }
}
