import 'package:flutter/material.dart';
import '../theme/app_text_styles.dart';

class ChoiceOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const ChoiceOption(this.value, this.label, {this.icon});
}

/// The toggle used for every either/or choice in the app, so both options
/// are always visible. Pass a null [onChanged] to show it disabled.
class ChoiceToggle<T> extends StatelessWidget {
  final List<ChoiceOption<T>> options;
  final T value;
  final ValueChanged<T>? onChanged;

  const ChoiceToggle({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        segments: options
            .map(
              (o) => ButtonSegment<T>(
                value: o.value,
                icon: o.icon != null ? Icon(o.icon, size: 18) : null,
                label: Text(o.label),
              ),
            )
            .toList(),
        selected: {value},
        onSelectionChanged: onChanged == null ? null : (s) => onChanged!(s.first),
        showSelectedIcon: false,
      ),
    );
  }
}

/// Public / Private choice for a toy. Public toys appear in contacts'
/// catalogs and can be requested; private toys stay in the owner's toys.
class ListingToggle extends StatelessWidget {
  final bool isPublic;
  final ValueChanged<bool>? onChanged;

  const ListingToggle({super.key, required this.isPublic, required this.onChanged});

  static String description(bool isPublic) => isPublic
      ? 'Your contacts see it in their catalog and can request it.'
      : 'Kept in your toys and nobody can request it. Contacts can still see it on your profile and mark it as a priority.';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Privacy', style: AppTextStyles.microUpper),
        const SizedBox(height: 8),
        ChoiceToggle<bool>(
          value: isPublic,
          onChanged: onChanged,
          options: const [
            ChoiceOption(false, 'Private', icon: Icons.lock_outline),
            ChoiceOption(true, 'Public', icon: Icons.public),
          ],
        ),
        const SizedBox(height: 6),
        Text(description(isPublic), style: AppTextStyles.labelSec),
      ],
    );
  }
}

