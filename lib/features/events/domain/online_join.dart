import 'package:finnet/core/utils/json_read.dart';

/// An online event's join link for the ticket's holder (backend batch 17:
/// `online_join` on `GET /events/tickets/{code}`, and
/// `GET /events/tickets/{code}/join`). The link is given only from 15
/// minutes before the start until the end ([status] `open`).
class OnlineJoin {
  const OnlineJoin({
    required this.online,
    this.platform,
    this.opensAt,
    this.endsAt,
    this.status,
    this.joinUrl,
  });

  final bool online;

  /// "Google Meet", "Zoom", "Microsoft Teams", "YouTube"; null otherwise.
  final String? platform;
  final DateTime? opensAt;
  final DateTime? endsAt;

  /// open, not_yet, ended, no_link, unavailable.
  final String? status;

  /// Only while [status] is `open`.
  final String? joinUrl;

  bool get isOpen => status == 'open' && (joinUrl ?? '').isNotEmpty;

  static OnlineJoin? fromJson(Object? json) {
    final o = jsonObject(json);
    if (o == null) return null;
    final online = jsonBool(o['online']) ?? false;
    if (!online) return const OnlineJoin(online: false);
    return OnlineJoin(
      online: true,
      platform: jsonString(o['platform']),
      opensAt: jsonDate(o['opens_at'])?.toLocal(),
      endsAt: jsonDate(o['ends_at'])?.toLocal(),
      status: jsonString(o['status']),
      joinUrl: jsonString(o['join_url']),
    );
  }
}
