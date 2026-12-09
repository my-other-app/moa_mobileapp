import 'package:dio/dio.dart';
import 'package:finnet/core/network/dio_client.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/core/utils/json_read.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One "Download my data" request (`GET /user/data-export` item).
class DataExport {
  const DataExport({
    required this.id,
    required this.status,
    this.requestedAt,
    this.readyAt,
    this.expiresAt,
    this.sizeBytes,
  });

  final String id;

  /// pending, ready, failed or expired.
  final String status;
  final DateTime? requestedAt;
  final DateTime? readyAt;
  final DateTime? expiresAt;
  final int? sizeBytes;

  bool get pending => status == 'pending';
  bool get ready => status == 'ready';

  static DataExport? fromJson(Object? json) {
    final o = jsonObject(json);
    final id = jsonString(o?['id']);
    if (o == null || id == null) return null;
    return DataExport(
      id: id,
      status: jsonString(o['status']) ?? 'pending',
      requestedAt: jsonDate(o['requested_at'])?.toLocal(),
      readyAt: jsonDate(o['ready_at'])?.toLocal(),
      expiresAt: jsonDate(o['expires_at'])?.toLocal(),
      sizeBytes: jsonInt(o['size_bytes']),
    );
  }
}

/// Why a data export was refused, in the app's words.
class DataExportRefused implements Exception {
  const DataExportRefused(this.code);

  /// EXPORT_IN_PROGRESS, EXPORT_DAILY_LIMIT or EXPORT_NOT_READY.
  final String code;

  String get message => switch (code) {
        'EXPORT_IN_PROGRESS' => 'Your copy is still being made. We’ll email you when it’s ready.',
        'EXPORT_DAILY_LIMIT' => 'You can ask for your data three times a day. Try again tomorrow.',
        'EXPORT_NOT_READY' => 'Your copy isn’t ready yet. We’ll email you when it is.',
        _ => 'Couldn’t do that just now. Try again later.',
      };
}

/// The server has no such route (a build from before batch 4 items 8/9).
class PrivacyUnsupported implements Exception {
  const PrivacyUnsupported();
}

/// Profile privacy (backend batch 4): leaderboard opt-out (item 8) and
/// "Download my data" (item 9). Waits on deploy; a 404/405 without an error
/// code means the server lacks the route ([PrivacyUnsupported]).
class PrivacyRepository {
  PrivacyRepository(this._dio);

  final Dio _dio;

  static bool _missing(Object e) {
    final s = statusCodeOf(e);
    return s == 405 || (s == 404 && errorCodeOf(e) == null);
  }

  Never _rethrow(Object e) {
    if (_missing(e)) throw const PrivacyUnsupported();
    final code = errorCodeOf(e);
    if (code != null && code.startsWith('EXPORT_')) throw DataExportRefused(code);
    throw e;
  }

  /// Leaderboards show "Asha K."; hidden, "A guest" / "Player #n".
  /// The server's value after the change.
  Future<bool> setLeaderboardHidden(bool hidden) async {
    try {
      final res = await _dio.patch<dynamic>('/user/preferences', data: {'leaderboard_hidden': hidden});
      return jsonBool(jsonObject(res.data)?['leaderboard_hidden']) ?? hidden;
    } catch (e) {
      _rethrow(e);
    }
  }

  /// Newest first.
  Future<List<DataExport>> exports() async {
    try {
      final res = await _dio.get<dynamic>('/user/data-export');
      return [
        for (final row in jsonObjects(jsonObject(res.data)?['items']))
          if (DataExport.fromJson(row) case final x?) x,
      ];
    } catch (e) {
      _rethrow(e);
    }
  }

  /// Asks for a new copy; an email says when it is ready.
  Future<DataExport?> requestExport() async {
    try {
      final res = await _dio.post<dynamic>('/user/data-export');
      return DataExport.fromJson(res.data);
    } catch (e) {
      _rethrow(e);
    }
  }

  /// A link valid for [expiresIn] seconds.
  Future<({Uri url, int expiresIn})> downloadLink(String exportId) async {
    try {
      final res = await _dio.get<dynamic>('/user/data-export/${Uri.encodeComponent(exportId)}/download');
      final o = jsonObject(res.data);
      final url = Uri.tryParse(jsonString(o?['url']) ?? '');
      if (url == null) throw const DataExportRefused('EXPORT_NOT_READY');
      return (url: url, expiresIn: jsonInt(o?['expires_in']) ?? 600);
    } catch (e) {
      if (e is DataExportRefused) rethrow;
      _rethrow(e);
    }
  }
}

final privacyRepositoryProvider = Provider<PrivacyRepository>((ref) => PrivacyRepository(ref.watch(dioProvider)));
