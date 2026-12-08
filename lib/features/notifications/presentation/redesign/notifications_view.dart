import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_app_bar.dart';
import 'package:finnet/core/design/widgets/moa_button.dart';
import 'package:finnet/core/design/widgets/moa_feed.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_notification_item.dart';
import 'package:flutter/material.dart';

/// A day group of notifications ("Today", "This week").
class NotificationGroupView {
  const NotificationGroupView(this.label, this.items);
  final String label;

  /// [MoaNotificationItem]s.
  final List<Widget> items;
}

/// Notifications (Figma H6 467:19811 / H7 467:19963): the app bar with the
/// settings cog, All / Unread, then the groups; "Mark all as read" on the
/// first group while anything is unread. No groups: H7's empty state.
class NotificationsView extends StatelessWidget {
  const NotificationsView({
    super.key,
    required this.unreadOnly,
    required this.onUnreadOnly,
    required this.unreadCount,
    required this.groups,
    required this.onSettings,
    this.onMarkAllRead,
    this.footer,
    this.controller,
    this.physics,
  });

  final bool unreadOnly;
  final ValueChanged<bool> onUnreadOnly;
  final int unreadCount;
  final List<NotificationGroupView> groups;
  final VoidCallback? onSettings;
  final VoidCallback? onMarkAllRead;
  final Widget? footer;
  final ScrollController? controller;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final c = context.moa;
    final tabs = MoaToggleTabs(
      labels: ['All', unreadCount > 0 ? 'Unread · $unreadCount' : 'Unread'],
      selected: unreadOnly ? 1 : 0,
      onSelect: (i) => onUnreadOnly(i == 1),
    );
    final Widget body;
    if (groups.isEmpty) {
      body = ListView(
        key: const ValueKey('notifications-empty'),
        physics: physics,
        padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, MoaSpace.s48),
        children: [
          tabs,
          const SizedBox(height: MoaSpace.s16),
          Padding(
            padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s48, MoaSpace.s16, MoaSpace.s16),
            child: Column(children: [
              const Image(image: AssetImage('assets/images/community_illustration.png'), width: 183, height: 143),
              const SizedBox(height: MoaSpace.s12),
              Text((unreadOnly ? 'No unread notifications' : 'No notifications to show').toUpperCase(),
                  textAlign: TextAlign.center, style: MoaType.sectionTitle.copyWith(color: c.ink)),
              const SizedBox(height: MoaSpace.s12),
              Text('We’ll let you know about tickets, venue changes, certificates and club news.',
                  textAlign: TextAlign.center, style: MoaType.lede.copyWith(color: c.muted)),
              const SizedBox(height: MoaSpace.s12),
              MoaButton(
                  label: 'Notification settings',
                  onPressed: onSettings,
                  variant: MoaButtonVariant.ghost,
                  expand: true),
            ]),
          ),
        ],
      );
    } else {
      body = ListView(
        key: const ValueKey('notifications-list'),
        controller: controller,
        physics: physics,
        padding: const EdgeInsets.only(bottom: MoaSpace.s48),
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(MoaSpace.s16, MoaSpace.s8, MoaSpace.s16, MoaSpace.s12), child: tabs),
          for (final (i, g) in groups.indexed) ...[
            MoaListSectionHead(
              label: g.label,
              top: i == 0 ? MoaSpace.s4 : MoaSpace.s12,
              link: i == 0 && onMarkAllRead != null ? 'Mark all as read' : null,
              onLink: onMarkAllRead,
            ),
            ...g.items,
          ],
          if (footer != null) footer!,
        ],
      );
    }
    return ColoredBox(
      color: c.bg,
      child: Column(children: [
        MoaAppBar(
          title: 'Notifications',
          action: MoaIcons.settings,
          actionLabel: 'Notification settings',
          onAction: onSettings,
        ),
        Expanded(child: body),
      ]),
    );
  }
}
