import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../api/gifts_api.dart';
import '../../api/profile_api.dart';
import '../../api/toys_api.dart';
import '../../models/contact_model.dart';
import '../../models/priority_entry_model.dart';
import '../../models/toy_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_snackbar.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_widgets.dart';

/// Pick a contact to gift [toy] to. People who marked priority on the toy are
/// shown first, in the order they asked.
class GiftToyScreen extends StatefulWidget {
  final ToyModel toy;
  const GiftToyScreen({super.key, required this.toy});

  @override
  State<GiftToyScreen> createState() => _GiftToyScreenState();
}

class _GiftToyScreenState extends State<GiftToyScreen> {
  final _msgCtrl = TextEditingController();
  List<PriorityEntryModel> _queue = [];
  List<ContactModel> _contacts = [];
  int? _selectedUserId;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        ToysApi.getPriorityQueue(widget.toy.toyId),
        ProfileApi.getContacts(),
      ]);
      if (!mounted) return;
      setState(() {
        _queue = results[0] as List<PriorityEntryModel>;
        _contacts = results[1] as List<ContactModel>;
        // Pre-select the first eligible person in the queue.
        _selectedUserId ??= _queue.where((e) => e.isContact).firstOrNull?.user.userId;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  UserModel? get _selectedUser {
    final id = _selectedUserId;
    if (id == null) return null;
    return _queue.where((e) => e.user.userId == id).firstOrNull?.user ??
        _contacts.where((c) => c.contactId == id).firstOrNull?.contactUser;
  }

  Future<void> _send() async {
    final user = _selectedUser;
    if (user == null) {
      AppSnackbar.error(context, 'Choose who to gift this toy to');
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Send gift?'),
        content: Text(
          'Offer "${widget.toy.toyName}" to ${user.name}? '
          'Ownership moves to them once they accept.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Send')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _sending = true);
    try {
      await GiftsApi.create(
        toyId: widget.toy.toyId,
        toUserId: user.userId,
        message: _msgCtrl.text.trim(),
      );
      if (!mounted) return;
      AppSnackbar.success(context, 'Gift sent to ${user.name}');
      Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Gift a Toy')),
      body: _loading
          ? const LoadingWidget()
          : _error != null
              ? ErrorWidget2(message: _error!, onRetry: _load)
              : Column(
                  children: [
                    Expanded(child: _buildList()),
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: AppColors.surfaceContainer,
                      child: SafeArea(
                        top: false,
                        child: PrimaryButton(
                          label: _selectedUser == null
                              ? 'Choose a recipient'
                              : 'Gift to ${_selectedUser!.name.split(' ').first}',
                          isLoading: _sending,
                          onTap: _selectedUser == null ? null : _send,
                          leading: const Icon(
                            Icons.card_giftcard_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildList() {
    final queuedIds = _queue.map((e) => e.user.userId).toSet();
    final otherContacts =
        _contacts.where((c) => !queuedIds.contains(c.contactId)).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          child: Row(
            children: [
              AppNetworkImage(
                imageUrl: widget.toy.primaryImageUrl,
                width: 56,
                height: 56,
                borderRadius: BorderRadius.circular(10),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(widget.toy.toyName, style: AppTextStyles.title)),
            ],
          ),
        ),
        const SizedBox(height: 20),

        if (_queue.isNotEmpty) ...[
          Row(
            children: [
              const Icon(Icons.star_rounded, color: AppColors.star, size: 16),
              const SizedBox(width: 6),
              Text('WANTS THIS TOY (IN ORDER)', style: AppTextStyles.microUpper),
            ],
          ),
          const SizedBox(height: 8),
          ..._queue.map((e) => _RecipientTile(
                user: e.user,
                selected: _selectedUserId == e.user.userId,
                enabled: e.isContact,
                badge: '#${e.position}',
                subtitle: e.isContact ? null : 'Not in your contacts',
                onTap: () => setState(() => _selectedUserId = e.user.userId),
              )),
          const SizedBox(height: 20),
        ],

        Text('YOUR CONTACTS', style: AppTextStyles.microUpper),
        const SizedBox(height: 8),
        if (_contacts.isEmpty)
          const EmptyWidget(
            title: 'No contacts yet',
            subtitle: 'Sync your phone contacts from Profile → Contacts',
            icon: Icons.people_outline,
          )
        else if (otherContacts.isEmpty)
          Text('All your contacts are in the queue above.', style: AppTextStyles.labelSec)
        else
          ...otherContacts.map((c) => _RecipientTile(
                user: c.contactUser ??
                    UserModel(userId: c.contactId, name: 'User', email: ''),
                selected: _selectedUserId == c.contactId,
                enabled: true,
                onTap: () => setState(() => _selectedUserId = c.contactId),
              )),

        const SizedBox(height: 20),
        TextField(
          controller: _msgCtrl,
          maxLines: 3,
          maxLength: 500,
          decoration: InputDecoration(
            hintText: 'Add a note (optional)...',
            hintStyle: AppTextStyles.bodySec,
          ),
        ),
      ],
    );
  }
}

class _RecipientTile extends StatelessWidget {
  final UserModel user;
  final bool selected;
  final bool enabled;
  final String? badge;
  final String? subtitle;
  final VoidCallback onTap;

  const _RecipientTile({
    required this.user,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.badge,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.5,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderMed,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              if (badge != null)
                Container(
                  margin: const EdgeInsets.only(right: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.warningLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(badge!, style: AppTextStyles.micro.copyWith(color: AppColors.warning)),
                ),
              UserAvatar(imageUrl: user.profilePic, name: user.name, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.name, style: AppTextStyles.bodyMed),
                    if (subtitle != null) Text(subtitle!, style: AppTextStyles.labelSec),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                color: selected ? AppColors.primary : AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
