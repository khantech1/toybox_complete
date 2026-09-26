import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../api/profile_api.dart';
import '../../models/contact_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_snackbar.dart';
import '../../utils/contact_sync_helper.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/state_widgets.dart';
import 'contact_profile_screen.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<ContactModel> _contacts = [];
  bool _loading = true;
  bool _syncing = false;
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
      final contacts = await ProfileApi.getContacts();
      contacts.sort((a, b) =>
          (a.contactUser?.name ?? '').toLowerCase().compareTo((b.contactUser?.name ?? '').toLowerCase()));
      if (mounted) setState(() => _contacts = contacts);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sync() async {
    setState(() => _syncing = true);
    try {
      await ContactSyncHelper.syncPhoneContacts();
      await _load();
      if (mounted) AppSnackbar.success(context, 'Contacts synced');
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _remove(ContactModel c) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove contact'),
        content: Text('Remove ${c.contactUser?.name ?? 'this contact'} from your contacts?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ProfileApi.removeContact(c.contactId);
      if (mounted) setState(() => _contacts.remove(c));
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Contacts'),
        actions: [
          _syncing
              ? const Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                  ),
                )
              : IconButton(
                  tooltip: 'Sync phone contacts',
                  icon: const Icon(Icons.sync_rounded),
                  onPressed: _sync,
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
                  child: _contacts.isEmpty
                      ? ListView(
                          children: [
                            const SizedBox(height: 100),
                            EmptyWidget(
                              title: 'No contacts yet',
                              subtitle:
                                  'Sync your phone contacts to find friends who use ToyBox',
                              icon: Icons.people_outline,
                              action: TextButton.icon(
                                onPressed: _sync,
                                icon: const Icon(Icons.sync_rounded),
                                label: const Text('Sync contacts'),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _contacts.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, indent: 72, color: AppColors.border),
                          itemBuilder: (_, i) {
                            final c = _contacts[i];
                            final u = c.contactUser;
                            return ListTile(
                              tileColor: AppColors.surfaceContainer,
                              leading: UserAvatar(imageUrl: u?.profilePic, name: u?.name, size: 44),
                              title: Text(u?.name ?? 'User', style: AppTextStyles.bodyMed),
                              subtitle: u?.address != null
                                  ? Text(u!.address!, style: AppTextStyles.labelSec)
                                  : null,
                              trailing: PopupMenuButton<String>(
                                onSelected: (_) => _remove(c),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(value: 'remove', child: Text('Remove contact')),
                                ],
                              ),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ContactProfileScreen(userId: c.contactId),
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
