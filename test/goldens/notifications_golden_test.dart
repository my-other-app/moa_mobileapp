// Notifications (Figma H6 467:19811 / dark 467:19945, 393x919) and all
// caught up (H7 467:19963 / dark 467:20023, 393x852), with Figma's copy.
@Tags(['golden'])
library;

import 'package:finnet/core/design/widgets/moa_icon.dart';
import 'package:finnet/core/design/widgets/moa_notification_item.dart';
import 'package:finnet/features/notifications/presentation/redesign/notifications_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void _noop() {}

Widget _screen(double h, Widget body) => SizedBox(
      width: 393,
      height: h,
      child: Column(children: [
        const SizedBox(height: 54), // status bar (system; masked)
        Expanded(child: body),
        const SizedBox(height: 34), // gesture bar (system; masked)
      ]),
    );

MoaNotificationItem _n(MoaIcons i, String t, String d, String w, {bool unread = false}) =>
    MoaNotificationItem(icon: i, title: t, detail: d, when: w, unread: unread, onTap: _noop);

Widget notifications() => _screen(
      919,
      NotificationsView(
        physics: const NeverScrollableScrollPhysics(),
        unreadOnly: false,
        onUnreadOnly: (_) {},
        unreadCount: 3,
        onSettings: _noop,
        onMarkAllRead: _noop,
        groups: [
          NotificationGroupView('Today', [
            _n(MoaIcons.ticket, 'Build with AI starts in 3 days', 'Doors open 08:30 at Gate 2. Your ticket works offline.',
                '1 h ago', unread: true),
            _n(MoaIcons.award, 'Your certificate is ready', 'Blender workshop · IEDC CET. Add it to LinkedIn in one tap.',
                '3 h ago', unread: true),
            _n(MoaIcons.megaphone, 'Tinkerhub CET posted', 'Registrations are open for Oasis Hackathon 6.0.', '5 h ago',
                unread: true),
          ]),
          NotificationGroupView('This week', [
            _n(MoaIcons.mapPin, 'Venue changed · Oasis Hackathon 6.0',
                'Now at Tinkerspace, Kochi. Your ticket still works.', 'Mon'),
            _n(MoaIcons.userPlus, 'Anjali M. saved your profile', 'You met at Flutter Forward Kochi. Save back?', 'Sun'),
            _n(MoaIcons.trophy, 'Quest complete · Booth quest', 'Collect your stickers at the help desk.', 'Sat'),
          ]),
        ],
      ),
    );

Widget notificationsEmpty() => _screen(
      852,
      NotificationsView(
        physics: const NeverScrollableScrollPhysics(),
        unreadOnly: false,
        onUnreadOnly: (_) {},
        unreadCount: 0,
        onSettings: _noop,
        groups: const [],
      ),
    );

void main() {
  goldenBoth('screen-H6-notifications', const Size(393, 919), notifications, fill: true);
  goldenBoth('screen-H7-notifications-empty', const Size(393, 852), notificationsEmpty, fill: true);
}
