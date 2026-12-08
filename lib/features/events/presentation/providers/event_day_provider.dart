import 'package:finnet/common/models/events/agenda_model.dart';
import 'package:finnet/common/models/events/live_model.dart';
import 'package:finnet/core/api/api_helper.dart';
import 'package:finnet/features/events/data/datasources/live_remote_datasource.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// An event's agenda (`/events/{id}/agenda`, public, cached); empty when it
/// has none or the call fails. Home's event-day "Next on stage" reads it.
final eventAgendaProvider = FutureProvider.autoDispose.family<Agenda, int>((ref, eventId) async {
  if (eventId <= 0) return const Agenda(items: []);
  try {
    final res = await APIService.instance.request('/events/$eventId/agenda', DioMethod.get, cache: CachePolicy.shared);
    final data = res.data;
    return data is Map<String, dynamic> ? Agenda.fromJson(data) : const Agenda(items: []);
  } catch (_) {
    return const Agenda(items: []);
  }
});

/// The live room's small banner view (`/events/{id}/live/banner`), read once
/// per visit; null when the server has none or cannot be reached.
final eventLiveBannerProvider = FutureProvider.autoDispose.family<LiveFeed?, int>((ref, eventId) async {
  if (eventId <= 0) return null;
  try {
    return await ref.watch(liveRemoteDataSourceProvider).fetchBanner(eventId);
  } catch (_) {
    return null;
  }
});

/// "Next on stage": the session on now (if any) then the next ones, [max]
/// in all, by start.
List<(AgendaItem, bool)> nextOnStage(Agenda agenda, DateTime now, {int max = 3}) {
  final items = [...agenda.items]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  final out = <(AgendaItem, bool)>[];
  for (final i in items) {
    final end = i.endsAt ?? i.startsAt.add(const Duration(hours: 1));
    if (!end.isAfter(now)) continue;
    out.add((i, !i.startsAt.isAfter(now)));
    if (out.length == max) break;
  }
  return out;
}
