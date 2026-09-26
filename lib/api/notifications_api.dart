import 'package:flutter/foundation.dart';
import '../models/notification_model.dart';
import '../utils/constants.dart';
import 'api_client.dart';

class NotificationsApi {
  NotificationsApi._();

  /// Shared unread count; bells listen to it, screens call [refreshUnread].
  static final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  static Future<List<NotificationModel>> getAll({bool unreadOnly = false, int page = 1}) async {
    final data = await ApiClient.get(AppConstants.notifications, params: {
      'unread_only': unreadOnly.toString(),
      'page': page.toString(),
      'page_size': '50',
    });
    return (data as List)
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  static Future<void> refreshUnread() async {
    try {
      final data = await ApiClient.get('${AppConstants.notifications}/unread-count');
      unreadCount.value = (data['count'] as num?)?.toInt() ?? 0;
    } catch (_) {
      // Badge is best-effort; ignore network errors.
    }
  }

  static Future<void> markRead(int notificationId) async {
    await ApiClient.put('${AppConstants.notifications}/$notificationId/read', {});
    if (unreadCount.value > 0) unreadCount.value--;
  }

  static Future<void> markAllRead() async {
    await ApiClient.put('${AppConstants.notifications}/read-all', {});
    unreadCount.value = 0;
  }
}
