import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_tab_bar.dart';
import 'package:finnet/features/events/presentation/widgets/saved_tickets_sync.dart';
import 'package:finnet/features/home_widget/presentation/event_day_sync.dart';
import 'package:finnet/features/home_widget/presentation/for_you_widget_sync.dart';
import 'package:finnet/features/home_widget/presentation/home_widget_sync.dart';
import 'package:finnet/features/home_widget/presentation/networking_widget_sync.dart';
import 'package:finnet/features/main/presentation/providers/navigation_index_provider.dart';
import 'package:finnet/features/main/presentation/widgets/personal_data_sync.dart';
import 'package:finnet/features/network/presentation/providers/network_saver.dart';
import 'package:finnet/shared/motion.dart' show Haptics;

export 'package:finnet/features/main/presentation/providers/navigation_index_provider.dart';

/// Each tab's page (owner, 8 Dec: Home, Explore, Tickets, Community,
/// Profile). Tickets keeps My events' path and Community opens the clubs; the
/// people you met (`/network`) are part of Community too.
const tabPaths = ['/', '/explore', '/events', '/clubs', '/profile'];

/// The tab whose page is at [path], when it is one of the bar's own:
/// 0 home, 1 explore, 2 tickets, 3 community, 4 profile.
int? tabIndexFor(String path) {
  final p = path.isEmpty ? '/' : path.toLowerCase();
  if (p == '/') return 0;
  for (final (root, index) in const [
    ('/explore', 1),
    ('/events', 2),
    ('/clubs', 3),
    ('/network', 3),
    ('/profile', 4),
  ]) {
    if (p == root || p == '$root/') return index;
  }
  return null;
}

/// Main shell widget that contains the bottom navigation bar.
///
/// This widget wraps the main navigation routes and provides
/// a persistent bottom navigation bar across all main screens.
///
/// Given the shell's [location], the bar follows it whenever it moves to
/// one of the tabs some other way than a tap -- a link, a push (the
/// recap's opens Network) -- so the tab lit is the page on show.
class MainShell extends ConsumerStatefulWidget {
  final Widget child;

  /// The shell's current path, from the router; null to follow taps only.
  final String? location;

  const MainShell({super.key, required this.child, this.location});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  void initState() {
    super.initState();
    _follow(widget.location);
  }

  @override
  void didUpdateWidget(MainShell old) {
    super.didUpdateWidget(old);
    if (old.location != widget.location) _follow(widget.location);
  }

  /// Light the tab at [location], once this frame is built.
  void _follow(String? location) {
    final index = location == null ? null : tabIndexFor(location);
    if (index == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tab = ref.read(navigationIndexProvider.notifier);
      if (tab.state != index) tab.state = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(navigationIndexProvider);
    // People saved with no signal are sent when the phone is back online,
    // whichever screen is up: the saver listens for that while it lives.
    ref.listen(networkSaverProvider, (_, __) {});

    return Scaffold(
      backgroundColor: context.moa.bg,
      // The bar floats (Figma "Tab Bar"). Pages end above it for now: the
      // SafeArea below takes the bar's height. Redesigned pages that scroll
      // under it (P9) read MediaQuery's bottom padding themselves.
      extendBody: true,
      // The signed-in screens: while they are up, the tickets on the phone
      // are kept current for the door, the notification switches and the
      // inbox are read ahead of the screens that show them, and the
      // home-screen widgets follow: "Next up" the tickets, "Networking" the
      // person's QR, name and network, "For you" the discover front page;
      // and on an event's day its card goes up on the lock screen.
      body: SavedTicketsSync(
        child: PersonalDataSync(
          child: HomeWidgetSyncScope(
            child: NetworkingWidgetSyncScope(
              child: ForYouWidgetSyncScope(
                child: EventDaySyncScope(
                  child: SafeArea(child: widget.child),
                ),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: MoaTabBar(
        current: MoaTab.values[currentIndex.clamp(0, MoaTab.values.length - 1)],
        onSelect: (tab) => _onItemTapped(context, ref, tab.index),
      ),
    );
  }

  void _onItemTapped(BuildContext context, WidgetRef ref, int index) =>
      goToTab(context, ref, index);
}

/// Open tab [index], as a tap on the bar does.
void goToTab(BuildContext context, WidgetRef ref, int index) {
  // Choosing another tab is felt; tapping the one already open is not.
  if (index != ref.read(navigationIndexProvider)) Haptics.selection();
  ref.read(navigationIndexProvider.notifier).state = index;
  context.go(tabPaths[index]);
}

/// The tab bar under a page that opens over the tabs (on the root
/// navigator) but that Figma draws with the bar: Find events, the clubs
/// directory and the topics (X3, X5-X8), with [tab] lit.
///
/// Why not put those routes in the shell: go_router (14.8) shows a shell
/// route pushed from a page over the tabs -- Find events from an event's
/// page, say -- under that page, out of sight. Over the tabs, with their
/// own bar, they open on top from anywhere, and links and signed-out
/// access stay exactly as they were. A tap on the bar goes to that tab, as
/// the shell's does.
class TabBarFrame extends ConsumerWidget {
  const TabBarFrame({super.key, required this.child, this.tab = MoaTab.explore});

  final Widget child;
  final MoaTab tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: context.moa.bg,
      extendBody: true,
      // The page ends above the bar, as the shell's pages do.
      body: SafeArea(top: false, child: child),
      bottomNavigationBar: MoaTabBar(
        current: tab,
        onSelect: (t) => goToTab(context, ref, t.index),
      ),
    );
  }
}
