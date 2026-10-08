import 'package:flutter/material.dart';
import '../models/child_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatters.dart';

/// Card for a child: name, age, birthday countdown and optional interests.
class ChildTile extends StatelessWidget {
  final ChildModel child;
  final VoidCallback? onTap;
  final Widget? trailing;

  /// Show "Hidden from contacts" for the parent's own list.
  final bool showVisibility;

  const ChildTile({
    super.key,
    required this.child,
    this.onTap,
    this.trailing,
    this.showVisibility = false,
  });

  @override
  Widget build(BuildContext context) {
    final soon = child.daysUntilBirthday <= 30;
    return Material(
      color: child.isBirthdayToday ? AppColors.warningLight : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: child.isBirthdayToday ? AppColors.star : AppColors.borderMed,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: soon ? AppColors.warningLight : AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  soon ? Icons.cake_rounded : Icons.child_care_rounded,
                  color: soon ? AppColors.warning : AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(child.name, style: AppTextStyles.bodyMed),
                    Text(
                      '${child.ageLabel} · ${Formatters.date(child.birthDate)}',
                      style: AppTextStyles.labelSec,
                    ),
                    Text(
                      child.countdownLabel,
                      style: AppTextStyles.label.copyWith(
                        color: soon ? AppColors.warning : AppColors.primary,
                      ),
                    ),
                    if (child.interests != null && child.interests!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Likes: ${child.interests}',
                          style: AppTextStyles.labelSec,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (showVisibility && !child.isVisibleToContacts)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Row(
                          children: [
                            const Icon(Icons.visibility_off_outlined,
                                size: 12, color: AppColors.textMuted),
                            const SizedBox(width: 4),
                            Text('Hidden from contacts', style: AppTextStyles.labelSec),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}
