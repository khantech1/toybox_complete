import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'app_text_field.dart';
import 'primary_button.dart';

/// Bottom sheet asking why a request is being declined. The reason is shown
/// to the other person. Returns the reason, or null if dismissed.
class DeclineReasonSheet extends StatefulWidget {
  final String title;
  final List<String> suggestions;

  const DeclineReasonSheet({super.key, required this.title, required this.suggestions});

  static const exchangeSuggestions = [
    'The offer doesn\'t match the value',
    'I\'m not interested in the offered toys',
    'I want to keep this toy for now',
    'The exchange type or return date doesn\'t suit me',
  ];

  static const giftSuggestions = [
    'We already have a similar toy',
    'It isn\'t suitable for my child\'s age',
    'We don\'t have space for it right now',
  ];

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required List<String> suggestions,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => DeclineReasonSheet(title: title, suggestions: suggestions),
    );
  }

  @override
  State<DeclineReasonSheet> createState() => _DeclineReasonSheetState();
}

class _DeclineReasonSheetState extends State<DeclineReasonSheet> {
  static const _maxLength = 500;

  final _ctrl = TextEditingController();

  String get _reason => _ctrl.text.trim();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _pick(String suggestion) {
    setState(() {
      _ctrl.text = suggestion;
      _ctrl.selection = TextSelection.collapsed(offset: suggestion.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderMed,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(widget.title, style: AppTextStyles.headline),
            const SizedBox(height: 4),
            Text(
              'Let them know why. They will see this reason.',
              style: AppTextStyles.bodySec,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.suggestions
                  .map(
                    (s) => ChoiceChip(
                      label: Text(s),
                      selected: _reason == s,
                      onSelected: (_) => _pick(s),
                      selectedColor: AppColors.primaryLight,
                      labelStyle: AppTextStyles.label.copyWith(
                        color: _reason == s ? AppColors.primary : AppColors.textSecondary,
                      ),
                      side: BorderSide(
                        color: _reason == s ? AppColors.primary : AppColors.borderMed,
                      ),
                      showCheckmark: false,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            AppTextField(
              label: 'Reason',
              hint: 'Write your own reason...',
              controller: _ctrl,
              maxLines: 3,
              onChanged: (_) => setState(() {}),
            ),
            if (_ctrl.text.length > _maxLength) ...[
              const SizedBox(height: 4),
              Text(
                'Please keep it under $_maxLength characters.',
                style: AppTextStyles.labelSec.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Decline',
              onTap: _reason.isEmpty || _ctrl.text.length > _maxLength
                  ? null
                  : () => Navigator.pop(context, _reason),
            ),
            const SizedBox(height: 10),
            SecondaryButton(label: 'Back', onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }
}
