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

/// Figma "Tab Bar", Platform=iOS (428:2230): floating bar inset 12, surface
/// fill, line border, 16 radius, tab-bar shadow; active tab is a lime pill.
/// Below it sits the home-indicator area (the system draws the handle; goldens
/// draw it with [debugShowHomeIndicator]).
class MoaTabBar extends StatelessWidget {
  const MoaTabBar({
    super.key,
    required this.current,
    required this.onSelect,
    this.badges = const {},
    this.debugShowHomeIndicator = false,
  });

  final MoaTab current;
  final ValueChanged<MoaTab> onSelect;
  final Map<MoaTab, int> badges;
  final bool debugShowHomeIndicator;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final bottom = debugShowHomeIndicator ? 34.0 : MediaQuery.viewPaddingOf(context).bottom;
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
              boxShadow: context.moaShadows.tabBar,
            ),
            child: Row(
              children: [
                for (final tab in MoaTab.values)
                  Expanded(
                    child: _TabItem(
                      tab: tab,
                      active: tab == current,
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
                      width: 134,
                      height: 5,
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
  const _TabItem({required this.tab, required this.active, required this.onTap, this.badge});

  final MoaTab tab;
  final bool active;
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
          height: 52,
          padding: const EdgeInsets.only(top: MoaSpace.s6, bottom: MoaSpace.s2),
          decoration: BoxDecoration(
            color: active ? c.accent : null,
            borderRadius: BorderRadius.circular(MoaRadius.md),
          ),
          child: Column(
            children: [
              SizedBox(
                width: 52,
                height: 28,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    MoaIcon(tab.icon, size: 22, color: fg),
                    if (badge != null && badge! > 0)
                      Positioned(
                        left: 32,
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
                            style: MoaType.tabLabel.copyWith(fontSize: 11, height: 1, color: c.onBadge),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: MoaSpace.s2),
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
