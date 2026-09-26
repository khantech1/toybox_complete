import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../api/notifications_api.dart';
import '../../models/notification_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_snackbar.dart';
import '../../utils/formatters.dart';
import '../../widgets/state_widgets.dart';
import '../gifts/gift_detail_screen.dart';
import '../requests/request_detail_screen.dart';
import '../toys/toy_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationModel> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await NotificationsApi.getAll();
      if (mounted) setState(() => _items = items);
      NotificationsApi.refreshUnread();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await NotificationsApi.markAllRead();
      if (mounted) {
        setState(() => _items = _items.map((n) => n.markedRead()).toList());
      }
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    }
  }

  Future<void> _open(int index) async {
    final n = _items[index];
    if (!n.isRead) {
      setState(() => _items[index] = n.markedRead());
      NotificationsApi.markRead(n.notificationId).catchError((_) {});
    }

    final Widget? target = n.giftId != null
        ? GiftDetailScreen(giftId: n.giftId!)
        : n.requestId != null
            ? RequestDetailScreen(requestId: n.requestId!)
            : n.toyId != null
                ? ToyDetailScreen(toyId: n.toyId!)
                : null;

    if (target != null) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => target));
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasUnread = _items.any((n) => !n.isRead);
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (hasUnread)
            TextButton(
              onPressed: _markAllRead,
              child: Text(
                'Mark all read',
                style: AppTextStyles.label.copyWith(color: AppColors.primary),
              ),
            ),
        ],
      ),
      body: _loading
          ? const LoadingWidget()
          : _error != null
              ? ErrorWidget2(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: _items.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 120),
                            EmptyWidget(
                              title: 'No notifications yet',
                              subtitle:
                                  'Exchange requests, gifts and toys you want will show up here',
                              icon: Icons.notifications_none_rounded,
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _items.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, color: AppColors.border),
                          itemBuilder: (_, i) => _NotificationTile(
                            item: _items[i],
                            onTap: () => _open(i),
                          ),
                        ),
                ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationModel item;
  final VoidCallback onTap;
  const _NotificationTile({required this.item, required this.onTap});

  (IconData, Color) get _icon {
    final t = item.type;
    if (t.startsWith('gift')) return (Icons.card_giftcard_rounded, AppColors.newBadge);
    if (t.startsWith('loan')) {
      return t == 'loan_overdue'
          ? (Icons.warning_amber_rounded, AppColors.error)
          : (Icons.schedule_rounded, AppColors.warning);
    }
    if (t == 'priority_toy_listed') return (Icons.star_rounded, AppColors.star);
    if (t.endsWith('declined') || t.endsWith('cancelled')) {
      return (Icons.cancel_outlined, AppColors.error);
    }
    return (Icons.swap_horiz_rounded, AppColors.primary);
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _icon;
    return Material(
      color: item.isRead ? AppColors.surfaceContainer : AppColors.primaryLight,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: item.isRead ? AppTextStyles.bodyMed : AppTextStyles.title,
                    ),
                    if (item.body != null) ...[
                      const SizedBox(height: 2),
                      Text(item.body!, style: AppTextStyles.bodySec),
                    ],
                    const SizedBox(height: 4),
                    Text(Formatters.relative(item.createdAt), style: AppTextStyles.labelSec),
                  ],
                ),
              ),
              if (!item.isRead)
                Container(
                  margin: const EdgeInsets.only(top: 6, left: 8),
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
