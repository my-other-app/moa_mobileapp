import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/sign_in_gate.dart';
import 'package:finnet/features/auth/presentation/widgets/email_verification_banner.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/home/presentation/redesign/discover_feed_page.dart';
import 'package:finnet/features/home/presentation/redesign/following_feed_page.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/features/home/presentation/redesign/for_you_feed_page.dart';
import 'package:finnet/features/home/presentation/redesign/home_for_you_view.dart';
import 'package:finnet/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:finnet/shared/widgets/custom_search_delegate.dart';

/// Where Home's search opens: Find events, its search box ready.
const homeSearchLocation = '$findEventsPath?focus=search';

/// Home: DISCOVER (the website's front page), then -- signed in -- FOR YOU
/// and FOLLOWING as before, with the verify-your-email banner above for an
/// email/password account that has not verified yet.
///
/// Signed out (H5) DISCOVER shows with the sign-in nudge and a Sign in
/// button; FOR YOU and FOLLOWING open sign-in.
/// DISCOVER's search opens Find events; FOR YOU's and FOLLOWING's search
/// their own feeds, as they always have.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  static const discoverTab = 'DISCOVER';
  static const signedInTabs = [discoverTab, 'FOR YOU', 'FOLLOWING'];
  /// Signed out the three tabs still show (Figma H5); FOR YOU and
  /// FOLLOWING open sign-in instead of switching.
  static const signedOutTabs = signedInTabs;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  int _tab = 0;

  void _search(String title) {
    if (title == HomePage.discoverTab) {
      context.push(homeSearchLocation);
      return;
    }
    showSearch(
      context: context,
      delegate: EventSearchDelegate(
        filterType: title == 'FOLLOWING' ? 'following' : 'for_you',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(isAuthenticatedProvider);
    final titles = signedIn ? HomePage.signedInTabs : HomePage.signedOutTabs;
    final tab = signedIn ? _tab.clamp(0, titles.length - 1) : 0;
    final unread = signedIn && ref.watch(notificationsProvider.select((s) => s.unreadCount)) > 0;

    // Redesign (P9, Figma H0/H1): the new header on MoaThemeScope; Discover
    // For you and Following are the new feeds (H0-H3).
    return MoaThemeScope(
      child: Column(
        children: [
          if (signedIn) const EmailVerificationBanner(),
          HomeHeaderBar(
            tabs: [for (final t in titles) _label(t)],
            selected: tab,
            onSelect: (i) {
              if (!signedIn && i > 0) {
                startSignIn(context, ref);
                return;
              }
              setState(() => _tab = i);
            },
            onSearch: () => _search(titles[tab]),
            onBell: signedIn ? () => context.push('/profile/notifications') : null,
            unread: unread,
            onSignIn: signedIn ? null : () => startSignIn(context, ref),
          ),
          Expanded(
            child: IndexedStack(
              index: tab,
              children: [
                const DiscoverFeedPage(),
                if (signedIn) ...const [ForYouFeedPage(), FollowingFeedPage()],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _label(String t) => switch (t) {
        'DISCOVER' => 'Discover',
        'FOR YOU' => 'For you',
        'FOLLOWING' => 'Following',
        _ => t,
      };
}
