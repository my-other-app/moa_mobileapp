import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/json_read.dart';

final feedbackSurveyDataSourceProvider =
    Provider<FeedbackSurveyDataSource>((ref) {
  return FeedbackSurveyDataSource(ref.watch(dioProvider));
});

/// One question of the organisers' survey: rating 1–5, nps 0–10, text, or
/// a choice (`kind: choice`, `options` as plain strings, `multiple` for
/// several) drawn as [single] or [multi] (E16).
enum SurveyKind { rating, nps, text, single, multi }

/// One answer of a choice question. The server's options are plain
/// strings: [key] is the string sent back, [label] what the card says.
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

  /// Words a text question offers to add (E17's "+ Wi-Fi" chips). No server
  /// field sends them yet, so they stay empty and the chips hidden.
  final List<String> suggestions;

  /// The agenda session the question is about (`session_id`), and its title
  /// from the form's `sessions` map.
  final String? sessionTitle;

  const SurveyQuestion({
    required this.key,
    required this.kind,
    required this.label,
    this.options = const [],
    this.suggestions = const [],
    this.sessionTitle,
  });

  bool get isChoice => kind == SurveyKind.single || kind == SurveyKind.multi;
}

/// The survey: the link's `PublicSurvey`, or the signed-in guest's own form
/// (`GET /events/{id}/my-feedback`, backend batch 8, waits on deploy).
class FeedbackSurvey {
  final String eventName;
  final String clubName;
  final String firstName;
  final List<SurveyQuestion> questions;

  /// They answered it already.
  final bool submitted;

  /// The server takes `show_name` (batch 8): E17's "Send without my name"
  /// switch shows. Read from the form carrying `show_name` (my-feedback
  /// always does); the link's form doesn't, so an older server never shows a
  /// switch it would ignore.
  final bool anonymousAllowed;

  /// The name was shown with the answers last time (my-feedback).
  final bool showName;

  /// Answers already given, to edit (my-feedback): rating/nps int, text
  /// String, choice String or List<String>.
  final Map<String, Object> answers;

  /// The registration the signed-in form is for (my-feedback).
  final String? registrationId;

  /// The event gives its certificate once the survey is answered (backend
  /// batch 9's per-event "Certificate after feedback" switch): E15's intro
  /// says "finishing unlocks your certificate".
  final bool certificateAfterFeedback;

  const FeedbackSurvey({
    this.eventName = '',
    this.clubName = '',
    this.firstName = '',
    this.questions = const [],
    this.submitted = false,
    this.anonymousAllowed = false,
    this.showName = false,
    this.answers = const {},
    this.registrationId,
    this.certificateAfterFeedback = false,
  });

  /// The longest text answer, as Figma's counter shows (backend batch 9
  /// enforces 300; today's server keeps up to 1000).
  static const textLimit = 300;

  factory FeedbackSurvey.fromJson(Map<String, dynamic> json) {
    final sessions = jsonObject(json['sessions']) ?? const <String, dynamic>{};
    return FeedbackSurvey(
      eventName: jsonText(json['event_name']),
      clubName: jsonText(json['club_name']),
      firstName: jsonText(json['first_name']),
      submitted: jsonBool(json['submitted']) ?? false,
      anonymousAllowed: json.containsKey('show_name'),
      showName: jsonBool(json['show_name']) ?? false,
      registrationId: jsonString(json['registration_id']),
      certificateAfterFeedback: jsonBool(json['certificate_after_feedback']) ?? false,
      answers: {
        if (jsonObject(json['answers']) case final Map<String, dynamic> given)
          for (final e in given.entries)
            if (_answer(e.value) case final Object v) e.key: v,
      },
      questions: [
        for (final q in jsonObjects(json['questions']))
          if (_question(q, sessions) case final SurveyQuestion question) question,
      ],
    );
  }
}

SurveyQuestion? _question(Map<String, dynamic> q, Map<String, dynamic> sessions) {
  final key = jsonString(q['key']);
  if (key == null) return null;
  final multiple = jsonBool(q['multiple']) ?? false;
  final kind = switch (jsonString(q['kind'])) {
    'rating' => SurveyKind.rating,
    'nps' => SurveyKind.nps,
    'text' => SurveyKind.text,
    'choice' => multiple ? SurveyKind.multi : SurveyKind.single,
    _ => null,
  };
  if (kind == null) return null;
  final options = _options(q);
  final choice = kind == SurveyKind.single || kind == SurveyKind.multi;
  if (choice && options.isEmpty) return null;
  final sessionId = jsonString(q['session_id']);
  return SurveyQuestion(
    key: key,
    kind: kind,
    label: jsonText(q['label'], key),
    options: choice ? options : const [],
    suggestions: [
      if (q['suggestions'] case final List<dynamic> words)
        for (final w in words)
          if (w is String && w.trim().isNotEmpty) w.trim(),
    ],
    sessionTitle: sessionId == null ? null : jsonString(jsonObject(sessions[sessionId])?['title']),
  );
}

/// Options are plain strings; an object `{key, label, note}` is read too.
List<SurveyOption> _options(Map<String, dynamic> q) => [
      if (q['options'] case final List<dynamic> raw)
        for (final o in raw)
          if (o is String && o.trim().isNotEmpty)
            SurveyOption(key: o, label: o)
          else if (o is Map && jsonString(o['key']) is String)
            SurveyOption(
              key: jsonString(o['key'])!,
              label: jsonText(o['label'], jsonString(o['key'])!),
              note: jsonString(o['note']),
            ),
    ];

Object? _answer(Object? v) => switch (v) {
      final int n => n,
      final num n => n.round(),
      final String t when t.isNotEmpty => t,
      final List<dynamic> l => [for (final x in l) if (x is String) x],
      _ => null,
    };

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

  /// [showName] null: the server doesn't take it (older read), so nothing
  /// is sent. "Send without my name" on means `show_name: false`.
  Future<void> submit(int eventId, String registrationId, String key,
      Map<String, Object> answers,
      {bool? showName}) async {
    await _dio.post<dynamic>(
      _path(eventId, registrationId),
      queryParameters: {'k': key},
      data: {'answers': answers, if (showName != null) 'show_name': showName},
      options: _anonymous,
    );
  }

  /// The signed-in guest's own form (backend batch 8, waits on deploy):
  /// `GET /events/{id}/my-feedback`. 404 NO_FEEDBACK_FORM when they have no
  /// checked-in registration or the survey isn't open; 404/405 on a server
  /// without the route.
  Future<FeedbackSurvey> fetchMine(int eventId) async {
    final response = await _dio.get<dynamic>('/events/$eventId/my-feedback');
    return FeedbackSurvey.fromJson(jsonObject(response.data) ?? const <String, dynamic>{});
  }

  /// `POST /events/{id}/my-feedback {answers, show_name}` (20 an hour).
  Future<void> submitMine(int eventId, Map<String, Object> answers, {required bool showName}) async {
    await _dio.post<dynamic>(
      '/events/$eventId/my-feedback',
      data: {'answers': answers, 'show_name': showName},
    );
  }
}
