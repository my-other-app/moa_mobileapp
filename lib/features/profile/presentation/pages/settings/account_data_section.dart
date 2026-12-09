import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:finnet/features/profile/data/privacy_repository.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/shared/utils/external_links.dart';
import 'package:finnet/shared/widgets/settings_row.dart';

/// "Show my name on leaderboards" (batch 4 item 8): on, boards show "Asha
/// K."; off, "A guest" (quests, live quiz) or "Player #n" (games). Hidden
/// while the profile carries no `leaderboard_hidden` (an older server).
class LeaderboardNameRow extends ConsumerStatefulWidget {
  const LeaderboardNameRow({super.key});

  static const rowKey = ValueKey('privacy-switch-leaderboard');

  @override
  ConsumerState<LeaderboardNameRow> createState() => _LeaderboardNameRowState();
}

class _LeaderboardNameRowState extends ConsumerState<LeaderboardNameRow> {
  bool? _pending;
  String? _error;

  Future<void> _set(bool shown) async {
    setState(() {
      _pending = shown;
      _error = null;
    });
    try {
      final hidden = await ref.read(privacyRepositoryProvider).setLeaderboardHidden(!shown);
      ref.read(profileProvider.notifier).leaderboardHiddenSaved(hidden);
      if (mounted) setState(() => _pending = null);
    } catch (_) {
      if (mounted) {
        setState(() {
          _pending = null;
          _error = 'Couldn’t change that. Try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hidden = ref.watch(profileProvider.select((s) => s.profile?.leaderboardHidden));
    if (hidden == null) return const SizedBox.shrink();
    final shown = _pending ?? !hidden;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SettingsRow(
        key: LeaderboardNameRow.rowKey,
        emoji: '🏆',
        label: 'Show my name on leaderboards',
        value: shown,
        onChanged: _pending == null ? _set : null,
      ),
      SettingsCaption(
        _error ?? 'Boards show your first name and initial, like “Asha K.”. Off, you’re “A guest”.',
        color: _error != null ? Colors.red : null,
      ),
      const SettingsDivider(),
    ]);
  }
}

/// "Download my data" (batch 4 item 9): asks for a copy (emailed when
/// ready), or opens the latest ready one. Refusals say why.
class DownloadMyDataRow extends ConsumerStatefulWidget {
  const DownloadMyDataRow({super.key});

  static const rowKey = ValueKey('settings-download-my-data');

  @override
  ConsumerState<DownloadMyDataRow> createState() => _DownloadMyDataRowState();
}

class _DownloadMyDataRowState extends ConsumerState<DownloadMyDataRow> {
  bool _busy = false;
  bool _unsupported = false;

  void _say(String text) => ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _tap() async {
    final repo = ref.read(privacyRepositoryProvider);
    setState(() => _busy = true);
    try {
      final list = await repo.exports();
      final ready = list.where((x) => x.ready).firstOrNull;
      if (ready != null) {
        final link = await repo.downloadLink(ready.id);
        await openExternally(link.url);
      } else if (list.any((x) => x.pending)) {
        _say(const DataExportRefused('EXPORT_IN_PROGRESS').message);
      } else {
        await repo.requestExport();
        _say('We’re making a copy of your data. We’ll email you a link when it’s ready.');
      }
    } on DataExportRefused catch (e) {
      _say(e.message);
    } on PrivacyUnsupported {
      if (mounted) setState(() => _unsupported = true);
    } catch (_) {
      _say('Couldn’t do that just now. Try again later.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_unsupported) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SettingsRow(
        key: DownloadMyDataRow.rowKey,
        emoji: '📦',
        label: _busy ? 'Download my data…' : 'Download my data',
        onTap: _busy ? null : _tap,
      ),
      const SettingsCaption('A copy of everything we hold about you, emailed as a link (kept 7 days).'),
      const SettingsDivider(),
    ]);
  }
}
