import 'package:flutter/material.dart';

import '../moa_theme.dart';
import 'moa_icon.dart';

/// The app's five tabs (owner, 8 Dec): Home, Explore, Tickets, Community, Profile.
enum MoaTab {
  home('Home', MoaIcons.home),
  explore('Explore', MoaIcons.compass),
  tickets('Tickets', MoaIcons.ticket),
  community('Community', MoaIcons.users),
  profile('Profile', MoaIcons.user);

  const MoaTab(this.label, this.icon);
  final String label;
  final MoaIcons icon;
}

/// Figma "Tab Bar" (428:2230), Platform=iOS or Android: floating bar inset 12,
/// surface fill, line border, 16 radius; active tab is a lime pill.
/// iOS: 52-tall items, 22 px icons in a 52x28 indicator, home indicator 34.
/// Android: 80-tall items, 24 px icons in a 64x32 indicator, gesture bar 24.
/// Below it sits the home-indicator area (the system draws the handle; goldens
/// draw it with [debugShowHomeIndicator]).
class MoaTabBar extends StatelessWidget {
  const MoaTabBar({
    super.key,
    required this.current,
    required this.onSelect,
    this.badges = const {},
    this.debugShowHomeIndicator = false,
    this.platform,
  });

  final MoaTab current;
  final ValueChanged<MoaTab> onSelect;
  final Map<MoaTab, int> badges;
  final bool debugShowHomeIndicator;

  /// Defaults to the theme's platform (Android draws the Android variant).
  final TargetPlatform? platform;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final android = (platform ?? Theme.of(context).platform) == TargetPlatform.android;
    final bottom = debugShowHomeIndicator ? (android ? 24.0 : 34.0) : MediaQuery.viewPaddingOf(context).bottom;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MoaSpace.s12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(MoaSpace.s6),
            decoration: BoxDecoration(
              color: c.bg,
              border: Border.all(color: c.line),
              borderRadius: BorderRadius.circular(MoaRadius.xl),
              boxShadow: android ? context.moaShadows.tabBarAndroid : context.moaShadows.tabBar,
            ),
            child: Row(
              children: [
                for (final tab in MoaTab.values)
                  Expanded(
                    child: _TabItem(
                      tab: tab,
                      active: tab == current,
                      android: android,
                      badge: badges[tab],
                      onTap: () => onSelect(tab),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: bottom,
            child: debugShowHomeIndicator
                ? Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: MoaSpace.s8),
                      width: android ? 108 : 134,
                      height: android ? 4 : 5,
                      decoration: BoxDecoration(color: c.ink, borderRadius: BorderRadius.circular(100)),
                    ),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.tab, required this.active, required this.android, required this.onTap, this.badge});

  final MoaTab tab;
  final bool active;
  final bool android;
  final int? badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final fg = active ? c.onAccent : c.muted;
    return Semantics(
      button: true,
      selected: active,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: android ? 80 : 52,
          padding: android
              ? const EdgeInsets.only(top: MoaSpace.s12, bottom: MoaSpace.s16)
              : const EdgeInsets.only(top: MoaSpace.s6, bottom: MoaSpace.s2),
          decoration: BoxDecoration(
            color: active ? c.accent : null,
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: android ? 64 : 52,
                height: android ? 32 : 28,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    MoaIcon(tab.icon, size: android ? 24 : 22, color: fg),
                    if (badge != null && badge! > 0)
                      Positioned(
                        left: android ? 38 : 32,
                        top: -4,
                        child: Container(
                          height: 16,
                          constraints: const BoxConstraints(minWidth: 16),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.badge,
                            border: Border.all(color: c.bg, width: 1.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$badge',
                            style: MoaType.tabLabel.copyWith(fontSize: 11, height: 1, color: c.onBadge).opsz,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(height: android ? MoaSpace.s4 : MoaSpace.s2),
              SizedBox(
                height: 14,
                child: Text(tab.label, maxLines: 1, softWrap: false, overflow: TextOverflow.visible,
                    style: MoaType.tabLabel.copyWith(color: fg)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
