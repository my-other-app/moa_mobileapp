import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/features/auth/presentation/providers/auth_provider.dart';
import 'package:finnet/features/auth/presentation/widgets/email_verification_banner.dart';
import 'package:finnet/features/discover/presentation/discover_navigation.dart';
import 'package:finnet/features/home/presentation/pages/home_page_tabs/discover_home_page.dart';
import 'package:finnet/features/home/presentation/pages/home_page_tabs/following_events_page.dart';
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
/// Signed out there is only DISCOVER: the other two are about the person.
/// DISCOVER's search opens Find events; FOR YOU's and FOLLOWING's search
/// their own feeds, as they always have.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  static const discoverTab = 'DISCOVER';
  static const signedInTabs = [discoverTab, 'FOR YOU', 'FOLLOWING'];
  static const signedOutTabs = [discoverTab];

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
    final tab = _tab.clamp(0, titles.length - 1);
    final following = titles.indexOf('FOLLOWING');
    final unread = signedIn && ref.watch(notificationsProvider.select((s) => s.unreadCount)) > 0;

    // Redesign (P9, Figma H1): the new header on MoaThemeScope; For you is
    // the new feed, Discover and Following keep their pages until their
    // own passes (H0, H2).
    return MoaThemeScope(
      child: Column(
        children: [
          if (signedIn) const EmailVerificationBanner(),
          HomeHeaderBar(
            tabs: [for (final t in titles) _label(t)],
            selected: tab,
            onSelect: (i) => setState(() => _tab = i),
            onSearch: () => _search(titles[tab]),
            onBell: signedIn ? () => context.push('/profile/notifications') : null,
            unread: unread,
          ),
          Expanded(
            child: IndexedStack(
              index: tab,
              children: [
                DiscoverHomePage(
                  onSeeFollowing: following < 0 ? null : () => setState(() => _tab = following),
                ),
                if (signedIn) ...const [ForYouFeedPage(), FollowingEventsPage()],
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
