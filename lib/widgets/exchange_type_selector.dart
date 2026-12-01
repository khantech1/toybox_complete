import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Values and labels for a toy's exchange_type: which exchanges the owner accepts.
class ToyExchangeTypes {
  ToyExchangeTypes._();

  static const permanent = 'permanent';
  static const temporary = 'temporary';
  static const any = 'any';

  static const values = [permanent, temporary, any];

  static String label(String type) => switch (type) {
        permanent => 'Permanent only',
        temporary => 'Temporary only',
        _ => 'Requester decides',
      };

  static String description(String type) => switch (type) {
        permanent => 'Ownership is swapped for good.',
        temporary => 'Toys are swapped and returned by an agreed date. Ownership does not change.',
        _ => 'The requester chooses a permanent or temporary exchange.',
      };

  static IconData icon(String type) => switch (type) {
        permanent => Icons.swap_horiz_rounded,
        temporary => Icons.schedule_rounded,
        _ => Icons.sync_alt_rounded,
      };
}

/// Lets a toy owner choose whether requests must be permanent, temporary,
/// or left to the requester.
class ExchangeTypeSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const ExchangeTypeSelector({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Exchange Type', style: AppTextStyles.microUpper),
        const SizedBox(height: 8),
        for (final type in ToyExchangeTypes.values) _option(type),
      ],
    );
  }

  Widget _option(String type) {
    final selected = value == type;
    return GestureDetector(
      onTap: () => onChanged(type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.borderMed,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              ToyExchangeTypes.icon(type),
              size: 20,
              color: selected ? AppColors.primary : AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ToyExchangeTypes.label(type),
                    style: AppTextStyles.bodyMed.copyWith(
                      color: selected ? AppColors.primary : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(ToyExchangeTypes.description(type), style: AppTextStyles.labelSec),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              size: 20,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
