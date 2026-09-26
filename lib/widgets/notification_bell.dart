import 'package:flutter/material.dart';
import '../api/notifications_api.dart';
import '../screens/notifications/notifications_screen.dart';
import '../theme/app_colors.dart';

/// App-bar bell with an unread badge, driven by [NotificationsApi.unreadCount].
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NotificationsApi.unreadCount,
      builder: (context, count, _) => IconButton(
        tooltip: 'Notifications',
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          );
          NotificationsApi.refreshUnread();
        },
        icon: Badge(
          isLabelVisible: count > 0,
          label: Text(count > 99 ? '99+' : '$count'),
          backgroundColor: AppColors.error,
          child: const Icon(Icons.notifications_none_rounded),
        ),
      ),
    );
  }
}
