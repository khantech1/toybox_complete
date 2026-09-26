import 'package:intl/intl.dart';

class Formatters {
  Formatters._();

  /// e.g. "Sep 26, 2026 3:30 PM" in the device's local time.
  static String dateTime(DateTime dt) => DateFormat.yMMMd().add_jm().format(dt.toLocal());

  /// e.g. "Sep 26, 2026" in the device's local time.
  static String date(DateTime dt) => DateFormat.yMMMd().format(dt.toLocal());

  /// e.g. "5m ago", "3h ago", "2d ago", or a date for older items.
  static String relative(DateTime dt) {
    final diff = DateTime.now().difference(dt.toLocal());
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return date(dt);
  }

  static String money(double? v) => 'Rs. ${(v ?? 0).toStringAsFixed(0)}';
}
