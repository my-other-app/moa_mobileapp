import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/utils/error_utils.dart';
import 'package:finnet/features/network/domain/network_links.dart';
import 'package:finnet/features/network/domain/profile.dart';
import 'package:finnet/features/network/presentation/providers/my_profile_provider.dart';
import 'package:finnet/features/profile/data/datasources/badge_remote_datasource.dart';
import 'package:finnet/features/profile/data/privacy_repository.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/profile/presentation/redesign/public_privacy_view.dart';
import 'package:finnet/features/profile/presentation/widgets/my_picture.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Public profile & privacy (Figma P4), from Profile's lime banner: how a
/// stranger sees them, and the switches for what shows. The card opens the
/// full editor (headline, links, projects, handle); the bar has My QR.
class PublicPrivacyPage extends ConsumerStatefulWidget {
  const PublicPrivacyPage({super.key});

  static const cardKey = ValueKey('privacy-card');
  static const qrKey = ValueKey('privacy-my-qr');
  static const collegeKey = ValueKey('privacy-college');
  static const badgesKey = ValueKey('privacy-badges');
  static const eventsKey = ValueKey('privacy-events');
  static const leaderboardKey = ValueKey('privacy-leaderboard');
  static const qrScanKey = ValueKey('privacy-qr-scan');

  @override
  ConsumerState<PublicPrivacyPage> createState() => _PublicPrivacyPageState();
}

class _PublicPrivacyPageState extends ConsumerState<PublicPrivacyPage> {
  /// Switches sent and not answered yet, by key: shown as chosen.
  final Map<String, bool> _pending = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(myProfileProvider.notifier).ensureLoaded();
    });
  }

  Future<void> _send(String key, bool value, Future<void> Function() call) async {
    setState(() => _pending[key] = value);
    try {
      await call();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Couldn’t change that. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _pending.remove(key));
    }
  }

  Future<void> _patch(String key, bool value, Map<String, dynamic> changes) =>
      _send(key, value, () => ref.read(myProfileProvider.notifier).update(changes));

  @override
  Widget build(BuildContext context) {
    return MoaThemeScope(child: Builder(builder: _build));
  }

  Widget _build(BuildContext context) {
    final c = context.moa;
    final state = ref.watch(myProfileProvider);
    final mine = state.profile;
    final me = ref.watch(profileProvider).profile;
    final badges = ref.watch(myBadgesProvider).valueOrNull;

    Widget body;
    if (mine == null) {
      body = Column(children: [
        Align(alignment: Alignment.centerLeft, child: BackButton(color: c.ink)),
        Expanded(
          child: state.error != null
              ? ErrorView(message: extractErrorMessage(state.error!, defaultMessage: 'Could not load your public profile.'), onRetry: () => ref.read(myProfileProvider.notifier).load())
              : const Center(child: AppSpinner()),
        ),
      ]);
    } else {
      final s = mine.settings;
      bool shown(String section) => s.audienceOf(section) != Audience.me;
      final college = _pending['college'] ?? shown('org');
      final showBadges = _pending['badges'] ?? shown('achievements');
      final events = _pending['events'] ?? s.showEvents;
      final scanning = _pending['scanning'] ?? s.scanningEnabled;
      final hidden = me?.leaderboardHidden;
      final onBoards = _pending['boards'] ?? (hidden == null ? null : !hidden);
      final orgName = mine.profile.org?.name ?? me?.organization?.name;

      PrivacySwitch sw(String key, Key k, MoaIcons icon, String title, bool value, ValueChanged<bool> onChanged,
              [String? detail]) =>
          (
            icon: icon,
            title: title,
            detail: detail,
            value: value,
            onChanged: _pending.containsKey(key) ? null : onChanged,
            key: k,
          );

      body = PublicPrivacyView(
        bottom: MediaQuery.paddingOf(context).bottom + 16,
        picture: const MyPicture(size: 64),
        name: mine.profile.fullName,
        college: college && orgName != null && orgName.trim().isNotEmpty ? orgName.trim() : null,
        badges: showBadges ? [for (final b in badges?.earned ?? const []) b.emoji] : const [],
        eventsShown: events,
        cardKey: PublicPrivacyPage.cardKey,
        onCard: () => context.push(editPublicProfileLocation),
        qrKey: PublicPrivacyPage.qrKey,
        onQr: () => context.push(myQrLocation),
        switches: [
          sw('college', PublicPrivacyPage.collegeKey, MoaIcons.graduationCap, 'College', college,
              (v) => _patch('college', v, {'visibility': s.visibilityJson({'org': v ? Audience.everyone : Audience.me})})),
          sw('badges', PublicPrivacyPage.badgesKey, MoaIcons.badgeCheck, 'Badges', showBadges,
              (v) => _patch('badges', v, {
                    'visibility': s.visibilityJson({'achievements': v ? Audience.everyone : Audience.me})
                  })),
          sw('events', PublicPrivacyPage.eventsKey, MoaIcons.ticket, 'Events I attended', events,
              (v) => _patch('events', v, {'show_events': v})),
          if (onBoards != null)
            sw('boards', PublicPrivacyPage.leaderboardKey, MoaIcons.trophy, 'Show me on leaderboards', onBoards,
                (v) => _send('boards', v, () async {
                      final hidden = await ref.read(privacyRepositoryProvider).setLeaderboardHidden(!v);
                      ref.read(profileProvider.notifier).leaderboardHiddenSaved(hidden);
                    }), 'Quiz and quest rankings'),
          sw('scanning', PublicPrivacyPage.qrScanKey, MoaIcons.qrCode, 'Let people add me by QR', scanning,
              (v) => _patch('scanning', v, {'scanning_enabled': v}), 'From My QR in Community'),
        ],
      );
    }
    return Scaffold(backgroundColor: c.bg, body: SafeArea(bottom: false, child: body));
  }
}
