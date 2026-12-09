import 'package:finnet/core/utils/json_read.dart';

/// One placing in the recap (named by team only, never by person).
class RecapWinner {
  const RecapWinner({required this.position, this.team, this.track, this.yours = false});

  final int position;
  final String? team;
  final String? track;
  final bool yours;
}

/// E12's recap of an event the signed-in guest registered for, once it is
/// over: `/events/info.recap` (backend batch 8 item 7, D9; waits on deploy).
class EventRecap {
  const EventRecap({
    this.attended = false,
    this.checkedInAt,
    this.teamName,
    this.showUps,
    this.projects,
    this.winners = const [],
    this.position,
  });

  final bool attended;
  final DateTime? checkedInAt;
  final String? teamName;

  /// The event's check-ins.
  final int? showUps;

  /// Complete competition submissions (batch 9 item 10, `recap.projects`);
  /// null from a server without it: the tile hides.
  final int? projects;
  final List<RecapWinner> winners;

  /// The viewer's own place, when the club recorded one.
  final int? position;

  RecapWinner? get first => winners.where((w) => w.position == 1).firstOrNull;

  static EventRecap? fromJson(Object? json) {
    final r = jsonObject(json);
    if (r == null) return null;
    final team = jsonObject(r['team']);
    return EventRecap(
      attended: jsonBool(r['attended']) ?? false,
      checkedInAt: DateTime.tryParse(jsonString(r['checked_in_at']) ?? '')?.toLocal(),
      teamName: jsonString(team?['name']),
      showUps: jsonInt(r['show_ups']),
      projects: jsonInt(r['projects']),
      position: jsonInt(r['position']),
      winners: [
        for (final w in jsonObjects(r['winners']))
          if (jsonInt(w['position']) case final int p)
            RecapWinner(
              position: p,
              team: jsonString(jsonObject(w['team'])?['name']) ?? jsonString(w['team']),
              track: jsonString(jsonObject(w['track'])?['name']) ?? jsonString(w['track']),
              yours: jsonBool(w['yours']) ?? false,
            ),
      ],
    );
  }
}

/// `/events/info.rating_chips` (batch 8, D11): the "What stood out?" choices.
List<String> ratingChipsFrom(Object? json) => [
      if (json is List)
        for (final c in json)
          if (c is String && c.trim().isNotEmpty) c.trim(),
    ];
