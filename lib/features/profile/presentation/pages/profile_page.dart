import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/features/network/domain/network_links.dart';
import 'package:finnet/features/network/presentation/providers/my_profile_provider.dart';
import 'package:finnet/features/network/presentation/widgets/profile_notices.dart';
import 'package:finnet/features/profile/data/datasources/badge_remote_datasource.dart';
import 'package:finnet/features/profile/presentation/providers/certificates_provider.dart';
import 'package:finnet/features/profile/presentation/providers/profile_provider.dart';
import 'package:finnet/features/profile/presentation/redesign/profile_view.dart';
import 'package:finnet/features/profile/presentation/sign_out.dart';
import 'package:finnet/features/profile/presentation/widgets/my_picture.dart';
import 'package:finnet/features/support/presentation/support_routes.dart';
import 'package:finnet/features/volunteer/data/door_today_repository.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/widgets/shimmer_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The Profile tab (Figma P1): the person, three tiles, the lime "See how
/// others see your profile" banner (their public profile, where My QR
/// lives), then the menu. Door mode shows only on a day they volunteer at a
/// door.
///
/// The menu is always there: none of it needs the profile to have loaded.
class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  /// Where the profile would be, when it could not be loaded.
  static const failedKey = ValueKey('profile-failed');

  /// The picture in the header. It is changed on Edit Profile.
  static const pictureKey = ValueKey('profile-picture');

  /// The lime banner into the public profile (was "My Public Profile").
  static const publicProfileKey = ValueKey('profile-public-profile');

  static const editKey = ValueKey('profile-edit');
  static const certificatesKey = ValueKey('profile-certificates');
  static const badgesKey = ValueKey('profile-badges');
  static const notificationsKey = ValueKey('profile-notifications');
  static const doorKey = ValueKey('profile-door-mode');
  static const settingsKey = ValueKey('profile-settings');
  static const helpKey = ValueKey('profile-help');
  static const logOutKey = ValueKey('profile-log-out');

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      ref.read(profileProvider.notifier).loadProfile();
      // The public profile: is it private, does the handle need a change.
      ref.read(myProfileProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MoaThemeScope(child: Builder(builder: _build));
  }

  Widget _build(BuildContext context) {
    final c = context.moa;
    final profileState = ref.watch(profileProvider);
    final profile = profileState.profile;
    final public = ref.watch(myProfileProvider).profile;

    // The shimmer only while there is nothing to show at all: the profile
    // saved on the phone is drawn at once, and stays while it is refreshed.
    if (profile == null && profileState.isLoading) {
      return Scaffold(backgroundColor: c.bg, body: const SafeArea(child: ShimmerProfileCard()));
    }
    // No profile, saved or fresh: say why where the profile would be, and
    // keep the menu below it.
    final failed = profile == null && profileState.error != null;

    final certificates = ref.watch(certificatesProvider).valueOrNull;
    final pinned = ref.watch(pinnedCertificatesProvider);
    final badges = ref.watch(myBadgesProvider).valueOrNull;
    final door = ref.watch(doorTodayProvider).valueOrNull ?? const [];

    final head = failed
        ? ErrorView(
            key: ProfilePage.failedKey,
            compact: true,
            message: profileState.error,
            onRetry: () => ref.read(profileProvider.notifier).loadProfile(),
          )
        : ProfileHead(
            picture: const MyPicture(key: ProfilePage.pictureKey, size: 76),
            name: profile?.fullName ?? 'User',
            line: profileCollegeLine(profile?.organization?.name, profile?.year),
          );

    final rows = <Widget>[
      ProfileMenuRow(
        key: ProfilePage.editKey,
        icon: MoaIcons.pencil,
        title: 'Edit profile',
        detail: 'Name, college, number, interests',
        onTap: () => context.push('/profile/edit'),
      ),
      ProfileMenuRow(
        key: ProfilePage.certificatesKey,
        icon: MoaIcons.award,
        title: 'My certificates',
        detail: certificatesLine(certificates?.length, pinned.length),
        onTap: () => context.push('/profile/certificates'),
      ),
      ProfileMenuRow(
        key: ProfilePage.badgesKey,
        icon: MoaIcons.badgeCheck,
        title: 'My badges',
        detail: badges == null ? null : badgesLine(badges.earned.length, badges.total),
        onTap: () => context.push('/profile/badges'),
      ),
      ProfileMenuRow(
        key: ProfilePage.notificationsKey,
        icon: MoaIcons.bell,
        title: 'Notifications',
        detail: 'What we send you and when',
        onTap: () => context.push('/profile/notifications'),
      ),
      if (door.isNotEmpty)
        ProfileMenuRow(
          key: ProfilePage.doorKey,
          icon: MoaIcons.scanLine,
          title: 'Door mode',
          detail: doorLine(door),
          door: true,
          onTap: () => door.length == 1
              ? context.push('/volunteer/scanner/${door.single.eventId}',
                  extra: {'eventName': door.single.name, 'clubName': door.single.clubName ?? ''})
              : context.push('/volunteer/events'),
        ),
      ProfileMenuRow(
        key: ProfilePage.settingsKey,
        icon: MoaIcons.settings,
        title: 'Settings',
        detail: 'Appearance, privacy, account',
        onTap: () => context.push('/profile/settings'),
      ),
      ProfileMenuRow(
        key: ProfilePage.helpKey,
        icon: MoaIcons.message,
        title: 'Help & support',
        onTap: () => context.push(SupportLocations.help),
      ),
      ProfileMenuRow(
        key: ProfilePage.logOutKey,
        icon: MoaIcons.logOut,
        title: 'Log out',
        chevron: false,
        divider: false,
        onTap: () => confirmSignOut(context, ref),
      ),
    ];

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: ProfileView(
          // The floating tab bar (the shell's extendBody) + 16.
          bottom: MediaQuery.paddingOf(context).bottom + 16,
          head: head,
          above: [
            // Every profile from before Feature 4 starts private.
            if (public != null && public.settings.isPrivate) const PrivateProfileCard(),
            if (public != null && public.handleNeedsChange)
              HandleNeedsChangeCard(onPick: () => context.push(editPublicProfileLocation)),
          ],
          tags: [
            for (final t in profile?.interests ?? const [])
              (emoji: t.emoji ?? '', label: t.name),
          ],
          events: profile?.eventsAttended?.toString() ?? '–',
          certificates: certificates?.length.toString() ?? '–',
          badges: badges?.earned.length.toString() ?? '–',
          onEvents: () => context.go('/events'),
          onCertificates: () => context.push('/profile/certificates'),
          onBadges: () => context.push('/profile/badges'),
          publicKey: ProfilePage.publicProfileKey,
          onPublic: () => context.push(editPublicProfileLocation),
          rows: rows,
        ),
      ),
    );
  }
}

/// "4 certificates · 2 pinned"; null while not read.
String? certificatesLine(int? count, int pinned) {
  if (count == null) return null;
  if (count == 0) return 'None yet';
  final n = count == 1 ? '1 certificate' : '$count certificates';
  return pinned > 0 ? '$n · $pinned pinned' : n;
}

/// "6 of 15 earned" ("6 earned" when the rest could not be read).
String badgesLine(int earned, int total) => total > earned ? '$earned of $total earned' : '$earned earned';

/// "You’re volunteering at Build with AI today".
String doorLine(List<DoorTodayEvent> events) => events.length == 1
    ? 'You’re volunteering at ${events.single.name} today'
    : 'You’re volunteering at ${events.length} events today';
