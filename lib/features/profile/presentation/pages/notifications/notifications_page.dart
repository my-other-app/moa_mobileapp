import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:finnet/core/design/moa_theme.dart';
import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_notification_item.dart';
import 'package:finnet/features/notifications/data/models/notification_model.dart';
import 'package:finnet/features/notifications/presentation/providers/notifications_provider.dart';
import 'package:finnet/features/notifications/presentation/redesign/notifications_view.dart';
import 'package:finnet/shared/widgets/error_view.dart';
import 'package:finnet/shared/widgets/app_spinner.dart';
import 'package:finnet/features/network/domain/network_links.dart' show networkSavesType;
import 'package:finnet/features/social/domain/share_kit.dart' show shareKitType;

/// The notifications inbox, redesigned (Figma H6/H7): All / Unread, the day
/// groups, "Mark all as read", the settings cog. The list is the
/// provider's, a page at a time; Unread filters the loaded pages.
class NotificationsNewPage extends ConsumerStatefulWidget {
  const NotificationsNewPage({super.key});

  @override
  ConsumerState<NotificationsNewPage> createState() =>
      _NotificationsNewPageState();
}

class _NotificationsNewPageState extends ConsumerState<NotificationsNewPage> {
  final ScrollController _scrollController = ScrollController();
  bool _unreadOnly = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(notificationsProvider.notifier).loadNotifications();
    });
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      ref.read(notificationsProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    return MoaThemeScope(
      child: Scaffold(
        body: SafeArea(bottom: false, child: _buildBody(state)),
      ),
    );
  }

  Widget _buildBody(NotificationsState state) {
    // The spinner only with nothing to show: the list on screen (saved or
    // from the last visit) stays while it is read again.
    if (state.isLoading && state.notifications.isEmpty) {
      return const Center(child: AppSpinner());
    }
    // Nothing saved and nothing fetched (offline: the offline state).
    if (state.error != null && state.notifications.isEmpty) {
      return ErrorView(
        message: state.error,
        onRetry: () =>
            ref.read(notificationsProvider.notifier).loadNotifications(),
      );
    }

    final shown = _unreadOnly
        ? state.notifications.where((n) => n.isUnread).toList()
        : state.notifications;
    final grouped = _groupNotifications(shown);
    return RefreshIndicator(
      onRefresh: () => ref.read(notificationsProvider.notifier).refresh(),
      child: NotificationsView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        unreadOnly: _unreadOnly,
        onUnreadOnly: (v) => setState(() => _unreadOnly = v),
        unreadCount: state.unreadCount,
        onSettings: () => context.push('/profile/settings'),
        onMarkAllRead: state.unreadCount > 0
            ? () => ref.read(notificationsProvider.notifier).markAllAsRead()
            : null,
        groups: [
          for (final g in grouped)
            NotificationGroupView(g.title, [
              for (final n in g.notifications)
                MoaNotificationItem(
                  key: ValueKey('notification-${n.id}'),
                  icon: notificationIcon(n),
                  title: n.title,
                  detail: n.description,
                  when: notificationWhen(n.createdAt, DateTime.now()),
                  unread: n.isUnread,
                  onTap: () => _handleNotificationTap(n),
                ),
            ]),
        ],
        footer: state.isLoadingMore
            ? const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: AppSpinner(strokeWidth: 2)))
            : null,
      ),
    );
  }

  void _handleNotificationTap(NotificationModel notification) {
    // Mark as read
    if (notification.isUnread) {
      ref.read(notificationsProvider.notifier).markAsRead(notification.id);
    }

    // Where it opens: the table a tapped push of its type uses too
    // (notification_routes.dart), with the row's event, else the push's
    // `event_id` in its data.
    final route = notification.route;
    if (route == null) return;
    // What the page can show before it has read anything itself.
    final eventName = notification.eventName;
    final Map<String, dynamic>? extra;
    if (route.startsWith('/volunteer/scanner/')) {
      extra = {
        'eventName': eventName ?? 'Event',
        'clubName': notification.fromClub?.name ?? '',
      };
    } else if (route.endsWith('/people')) {
      extra = {'eventName': eventName ?? ''};
    } else if (route.endsWith('/quest') && eventName != null) {
      // The quest page says whose quest it is.
      extra = {'eventName': eventName};
    } else {
      extra = null;
    }
    context.push(route, extra: extra);
  }

  List<_NotificationGroup> _groupNotifications(
      List<NotificationModel> notifications) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final weekAgo = today.subtract(const Duration(days: 7));

    final List<NotificationModel> todayList = [];
    final List<NotificationModel> yesterdayList = [];
    final List<NotificationModel> thisWeekList = [];
    final List<NotificationModel> earlierList = [];

    for (final n in notifications) {
      // The phone's day, not UTC's: a line from 00:30 in India was filed
      // under "Yesterday".
      final at = n.createdAt.toLocal();
      final date = DateTime(at.year, at.month, at.day);

      if (date == today) {
        todayList.add(n);
      } else if (date == yesterday) {
        yesterdayList.add(n);
      } else if (date.isAfter(weekAgo)) {
        thisWeekList.add(n);
      } else {
        earlierList.add(n);
      }
    }

    final groups = <_NotificationGroup>[];

    if (todayList.isNotEmpty) {
      groups.add(_NotificationGroup(title: 'Today', notifications: todayList));
    }
    if (yesterdayList.isNotEmpty) {
      groups.add(
          _NotificationGroup(title: 'Yesterday', notifications: yesterdayList));
    }
    if (thisWeekList.isNotEmpty) {
      groups.add(
          _NotificationGroup(title: 'This week', notifications: thisWeekList));
    }
    if (earlierList.isNotEmpty) {
      groups.add(
          _NotificationGroup(title: 'Earlier', notifications: earlierList));
    }

    return groups;
  }
}

class _NotificationGroup {
  final String title;
  final List<NotificationModel> notifications;

  _NotificationGroup({required this.title, required this.notifications});
}

/// The note's icon (Figma H6 uses Lucide icons, not the old emoji).
MoaIcons notificationIcon(NotificationModel n) {
  if (n.isQuest) return MoaIcons.trophy;
  return switch (n.type) {
    'certificate_generated' => MoaIcons.award,
    'club_announcement' || 'club_thread' || shareKitType || 'event_live_update' => MoaIcons.megaphone,
    'nearby_event' || 'venue_changed' => MoaIcons.mapPin,
    networkSavesType => MoaIcons.userPlus,
    'event_checkin' => MoaIcons.check,
    'new_event' || 'speaker_event' || 'event_reminder' => MoaIcons.calendar,
    'event_live_join' || 'event_live_started' || 'event_live_qa' => MoaIcons.bell,
    _ => MoaIcons.ticket,
  };
}

/// "1 h ago" today, else the weekday ("Mon") this week, else "12 Nov".
String notificationWhen(DateTime at, DateTime now) {
  final local = at.toLocal();
  final diff = now.difference(local);
  final today = DateTime(now.year, now.month, now.day);
  if (!local.isBefore(today)) {
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    return '${diff.inHours} h ago';
  }
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  if (today.difference(DateTime(local.year, local.month, local.day)).inDays < 7) return days[local.weekday - 1];
  return '${local.day} ${months[local.month - 1]}';
}
