import 'package:flutter/material.dart';
import '../models/contact_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'app_network_image.dart';
import 'primary_button.dart';

/// Who can see a toy. Mirrors the backend values.
class ToyVisibilityModes {
  static const all = 'all';
  static const except = 'except';
  static const only = 'only';
}

/// "Visible To" with three choices, the way WhatsApp does status privacy:
/// My contacts / My contacts except... / Only share with...
/// Choosing one of the last two opens a searchable contact picker.
class ContactVisibilitySelector extends StatelessWidget {
  final String mode;
  final List<int> selectedIds;
  final List<ContactModel> contacts;

  /// Called with the new mode and contact ids (left out for "except", shared with for "only").
  final void Function(String mode, List<int> ids) onChanged;

  const ContactVisibilitySelector({
    super.key,
    required this.mode,
    required this.selectedIds,
    required this.contacts,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context, String newMode) async {
    final ids = await ContactPickerSheet.show(
      context,
      mode: newMode,
      contacts: contacts,
      // Each list only makes sense for its own mode, so start fresh when switching.
      initial: newMode == mode ? selectedIds : const [],
    );
    if (ids == null) return; // Cancelled: keep the current choice.
    if (newMode == ToyVisibilityModes.except && ids.isEmpty) {
      onChanged(ToyVisibilityModes.all, const []);
    } else {
      onChanged(newMode, ids);
    }
  }

  String? _summary(String forMode) {
    if (forMode != mode || selectedIds.isEmpty) return null;
    final n = selectedIds.length;
    final people = n == 1 ? '1 contact' : '$n contacts';
    return forMode == ToyVisibilityModes.except ? '$people left out' : 'Shared with $people';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Visible To', style: AppTextStyles.microUpper),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderMed),
          ),
          child: Column(
            children: [
              _option(
                context,
                value: ToyVisibilityModes.all,
                title: 'My contacts',
                onTap: () => onChanged(ToyVisibilityModes.all, const []),
              ),
              const Divider(height: 1, color: AppColors.borderMed),
              _option(
                context,
                value: ToyVisibilityModes.except,
                title: 'My contacts except...',
                onTap: () => _pick(context, ToyVisibilityModes.except),
              ),
              const Divider(height: 1, color: AppColors.borderMed),
              _option(
                context,
                value: ToyVisibilityModes.only,
                title: 'Only share with...',
                onTap: () => _pick(context, ToyVisibilityModes.only),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          switch (mode) {
            ToyVisibilityModes.except => 'All your contacts except the ones you left out, including people you add later.',
            ToyVisibilityModes.only => 'Only the contacts you picked can see this toy.',
            _ => 'All your contacts can see this toy.',
          },
          style: AppTextStyles.labelSec,
        ),
      ],
    );
  }

  Widget _option(
    BuildContext context, {
    required String value,
    required String title,
    required VoidCallback onTap,
  }) {
    final selected = mode == value;
    final summary = _summary(value);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? AppColors.primary : AppColors.textMuted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.body),
                  if (summary != null)
                    Text(
                      summary,
                      style: AppTextStyles.labelSec.copyWith(
                        color: value == ToyVisibilityModes.except ? AppColors.error : AppColors.primary,
                      ),
                    ),
                ],
              ),
            ),
            if (value != ToyVisibilityModes.all)
              Text(
                selected ? 'Change' : '',
                style: AppTextStyles.label.copyWith(color: AppColors.primary),
              ),
            if (value != ToyVisibilityModes.all)
              const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Full-height sheet listing contacts with search and checkboxes.
/// Returns the chosen ids, or null if the user backs out.
class ContactPickerSheet extends StatefulWidget {
  final String mode;
  final List<ContactModel> contacts;
  final List<int> initial;

  const ContactPickerSheet({
    super.key,
    required this.mode,
    required this.contacts,
    required this.initial,
  });

  static Future<List<int>?> show(
    BuildContext context, {
    required String mode,
    required List<ContactModel> contacts,
    required List<int> initial,
  }) {
    return showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ContactPickerSheet(mode: mode, contacts: contacts, initial: initial),
    );
  }

  @override
  State<ContactPickerSheet> createState() => _ContactPickerSheetState();
}

class _ContactPickerSheetState extends State<ContactPickerSheet> {
  late final Set<int> _selected = {...widget.initial};
  String _query = '';

  bool get _isExcept => widget.mode == ToyVisibilityModes.except;
  Color get _accent => _isExcept ? AppColors.error : AppColors.primary;

  List<ContactModel> get _sorted {
    final list = [...widget.contacts]
      ..sort((a, b) => _name(a).toLowerCase().compareTo(_name(b).toLowerCase()));
    if (_query.isEmpty) return list;
    final q = _query.toLowerCase();
    return list.where((c) => _name(c).toLowerCase().contains(q)).toList();
  }

  static String _name(ContactModel c) => c.contactUser?.name ?? 'User';

  void _toggle(int id) => setState(() {
        if (!_selected.remove(id)) _selected.add(id);
      });

  @override
  Widget build(BuildContext context) {
    final visible = _sorted;
    final allVisibleSelected = visible.isNotEmpty && visible.every((c) => _selected.contains(c.contactId));
    final n = _selected.length;
    final canSave = _isExcept || n > 0;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: Column(
          children: [
            // ── Header ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isExcept ? 'My contacts except...' : 'Only share with...',
                          style: AppTextStyles.title,
                        ),
                        Text(
                          n == 0
                              ? (_isExcept ? 'No contacts left out' : 'No contacts selected')
                              : _isExcept
                                  ? '$n ${n == 1 ? 'contact' : 'contacts'} left out'
                                  : '$n ${n == 1 ? 'contact' : 'contacts'} selected',
                          style: AppTextStyles.labelSec.copyWith(color: n == 0 ? null : _accent),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Search ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: const InputDecoration(
                  hintText: 'Search contacts',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),

            if (widget.contacts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: visible.isEmpty
                          ? null
                          : () => setState(() {
                                if (allVisibleSelected) {
                                  _selected.removeAll(visible.map((c) => c.contactId));
                                } else {
                                  _selected.addAll(visible.map((c) => c.contactId));
                                }
                              }),
                      child: Text(allVisibleSelected ? 'Deselect all' : 'Select all'),
                    ),
                    const Spacer(),
                    if (n > 0)
                      TextButton(
                        onPressed: () => setState(_selected.clear),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
              ),

            // ── List ──────────────────────────────────────────────────
            Expanded(
              child: widget.contacts.isEmpty
                  ? Center(child: Text('You have no contacts yet', style: AppTextStyles.bodySec))
                  : visible.isEmpty
                      ? Center(child: Text('No contacts match "$_query"', style: AppTextStyles.bodySec))
                      : ListView.builder(
                          itemCount: visible.length,
                          itemBuilder: (_, i) {
                            final c = visible[i];
                            final selected = _selected.contains(c.contactId);
                            return ListTile(
                              onTap: () => _toggle(c.contactId),
                              leading: UserAvatar(
                                imageUrl: c.contactUser?.profilePic,
                                name: c.contactUser?.name,
                                size: 40,
                              ),
                              title: Text(_name(c), style: AppTextStyles.body),
                              subtitle: c.contactUser?.phoneNo != null
                                  ? Text(c.contactUser!.phoneNo!, style: AppTextStyles.labelSec)
                                  : null,
                              trailing: Icon(
                                selected
                                    ? (_isExcept ? Icons.remove_circle : Icons.check_circle)
                                    : Icons.radio_button_unchecked,
                                color: selected ? _accent : AppColors.textMuted,
                              ),
                            );
                          },
                        ),
            ),

            // ── Done ──────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: PrimaryButton(
                label: canSave ? 'Done' : 'Select at least one contact',
                onTap: canSave ? () => Navigator.pop(context, _selected.toList()) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
