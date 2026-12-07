import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(status.toLowerCase());
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: style.$2,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _labelFor(status.toLowerCase()),
        style: AppTextStyles.micro.copyWith(color: style.$1),
      ),
    );
  }

  String _labelFor(String s) {
    switch (s) {
      case 'active_loan':
        return 'ON LOAN';
      case 'overdue':
        return 'OVERDUE';
      default:
        return s.replaceAll('_', ' ').toUpperCase();
    }
  }

  (Color, Color) _styleFor(String s) {
    switch (s) {
      case 'completed':
      case 'returned':
      case 'accepted':
      case 'listed':
      case 'public':
        return (AppColors.success, AppColors.successLight);
      case 'pending':
        return (AppColors.warning, AppColors.warningLight);
      case 'active_loan':
      case 'borrowed':
        return (AppColors.primary, AppColors.primaryLight);
      case 'declined':
      case 'cancelled':
      case 'overdue':
        return (AppColors.error, AppColors.errorLight);
      default:
        return (AppColors.textSecondary, AppColors.border);
    }
  }
}
