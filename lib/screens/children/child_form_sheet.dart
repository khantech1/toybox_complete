import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../api/profile_api.dart';
import '../../models/child_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_snackbar.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/choice_toggle.dart';
import '../../widgets/primary_button.dart';

/// Bottom sheet to add or edit (and delete) one of the user's children.
/// Returns true when something changed.
class ChildFormSheet extends StatefulWidget {
  final ChildModel? child;
  const ChildFormSheet({super.key, this.child});

  static Future<bool> show(BuildContext context, {ChildModel? child}) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ChildFormSheet(child: child),
    );
    return changed == true;
  }

  @override
  State<ChildFormSheet> createState() => _ChildFormSheetState();
}

class _ChildFormSheetState extends State<ChildFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _interestsCtrl;
  final _dateCtrl = TextEditingController();
  DateTime? _birthDate;
  late bool _visible;
  bool _saving = false;

  bool get _isEdit => widget.child != null;

  @override
  void initState() {
    super.initState();
    final c = widget.child;
    _nameCtrl = TextEditingController(text: c?.name ?? '');
    _interestsCtrl = TextEditingController(text: c?.interests ?? '');
    _visible = c?.isVisibleToContacts ?? true;
    if (c != null) {
      _birthDate = c.birthDate;
      _dateCtrl.text = Formatters.date(c.birthDate);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _interestsCtrl.dispose();
    _dateCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 3, now.month, now.day),
      firstDate: DateTime(now.year - 25),
      lastDate: now,
      helpText: 'Birthday',
    );
    if (picked == null) return;
    setState(() {
      _birthDate = picked;
      _dateCtrl.text = Formatters.date(picked);
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await ProfileApi.updateChild(
          childId: widget.child!.childId,
          name: _nameCtrl.text.trim(),
          birthDate: _birthDate!,
          interests: _interestsCtrl.text,
          isVisibleToContacts: _visible,
        );
      } else {
        await ProfileApi.addChild(
          name: _nameCtrl.text.trim(),
          birthDate: _birthDate!,
          interests: _interestsCtrl.text,
          isVisibleToContacts: _visible,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove child'),
        content: Text('Remove ${widget.child!.name} from your profile?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await ProfileApi.deleteChild(widget.child!.childId);
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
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
              Row(
                children: [
                  Expanded(
                    child: Text(_isEdit ? 'Edit child' : 'Add a child', style: AppTextStyles.headline),
                  ),
                  if (_isEdit)
                    IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.delete_outline, color: AppColors.error),
                      onPressed: _saving ? null : _delete,
                    ),
                ],
              ),
              const SizedBox(height: 16),
              AppTextField(
                label: 'Name',
                hint: "Child's name",
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Please enter a name' : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Birthday',
                hint: 'Pick a date',
                controller: _dateCtrl,
                readOnly: true,
                onTap: _pickDate,
                suffixIcon: const Icon(Icons.cake_outlined, color: AppColors.primary),
                validator: (_) => _birthDate == null ? 'Please pick a birthday' : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                label: 'Interests (optional)',
                hint: 'e.g. dinosaurs, puzzles, dolls',
                controller: _interestsCtrl,
                textInputAction: TextInputAction.done,
              ),
              const SizedBox(height: 16),
              Text('Birthday Privacy', style: AppTextStyles.microUpper),
              const SizedBox(height: 8),
              ChoiceToggle<bool>(
                value: _visible,
                onChanged: (v) => setState(() => _visible = v),
                options: const [
                  ChoiceOption(false, 'Private', icon: Icons.lock_outline),
                  ChoiceOption(true, 'Public', icon: Icons.public),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _visible
                    ? 'Your contacts can see the birthday and send a gift.'
                    : 'Only you can see this birthday.',
                style: AppTextStyles.labelSec,
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: _isEdit ? 'Save' : 'Add Child',
                isLoading: _saving,
                onTap: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
