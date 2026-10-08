import 'package:flutter/material.dart';
import 'package:toybox/api/auth_api.dart';
import 'package:toybox/screens/auth/login_screen.dart';
import '../../api/profile_api.dart';
import '../../api/toys_api.dart';
import '../../api/api_client.dart';
import '../../models/user_model.dart';
import '../../models/toy_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../models/child_model.dart';
import '../../utils/app_snackbar.dart';
import '../../utils/shared_prefs.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/child_tile.dart';
import '../children/child_form_sheet.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/state_widgets.dart';
import '../contacts/contacts_screen.dart';
import '../toys/toy_detail_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

enum _ToyFilter { all, listed, unlisted, loans }

class _ProfileScreenState extends State<ProfileScreen> {
  UserModel? _user;
  List<ToyModel> _toys = [];
  List<ChildModel> _children = [];
  int? _me;
  _ToyFilter _filter = _ToyFilter.all;
  bool _loading = true;
  String? _error;

  List<ToyModel> get _ownedToys => _toys.where((t) => t.ownerUserId == _me).toList();

  List<ToyModel> get _filteredToys {
    switch (_filter) {
      case _ToyFilter.all:
        return _toys;
      case _ToyFilter.listed:
        return _toys.where((t) => t.ownerUserId == _me && t.isListed && !t.isOnLoan).toList();
      case _ToyFilter.unlisted:
        return _toys.where((t) => t.ownerUserId == _me && !t.isListed && !t.isOnLoan).toList();
      case _ToyFilter.loans:
        return _toys.where((t) => t.isOnLoan).toList();
    }
  }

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
      final me = await SharedPrefs.getUserId();
      final results = await Future.wait([
        ProfileApi.getMe(),
        ToysApi.getMyToys(),
        ProfileApi.getMyChildren(),
      ]);
      if (mounted) {
        setState(() {
          _me = me;
          _user = results[0] as UserModel;
          _toys = results[1] as List<ToyModel>;
          _children = results[2] as List<ChildModel>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        leadingWidth: 80,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: GestureDetector(
            onTap: () async {
              await AuthApi.logout();

              if (!context.mounted) return;

              Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Logout',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        title: const Text('Profile'),
        actions: [
          const NotificationBell(),
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: _user == null
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => EditProfileScreen(user: _user!),
                    ),
                  ).then((_) => _load()),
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
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    _buildHeader(),
                    _buildStats(),
                    _buildContactsTile(),
                    _buildChildren(),
                    _buildMyToys(),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildHeader() {
    final user = _user!;
    return Container(
      color: AppColors.surfaceContainer,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Column(
        children: [
          UserAvatar(imageUrl: user.profilePic, name: user.name, size: 88),
          const SizedBox(height: 14),
          Text(user.name, style: AppTextStyles.headline),
          const SizedBox(height: 4),
          if (user.address != null)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 2),
                Text(user.address!, style: AppTextStyles.bodySec),
              ],
            ),
          const SizedBox(height: 12),
          // Reliability badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.successLight,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.success.withOpacity(0.4)),
            ),
            child: Text(
              user.rating != null
                  ? '${user.rating!.toStringAsFixed(1)}/10 Reliability'
                  : 'New Member',
              style: AppTextStyles.label.copyWith(color: AppColors.success),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    final owned = _ownedToys;
    final listed = owned.where((t) => t.isListed && !t.isOnLoan).length;
    final onLoan = _toys.where((t) => t.isOnLoan).length;
    return Container(
      color: AppColors.surfaceContainer,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          _StatTile(value: '${owned.length}', label: 'TOYS OWNED'),
          Container(width: 1, height: 40, color: AppColors.border),
          _StatTile(value: '$listed', label: 'LISTED'),
          Container(width: 1, height: 40, color: AppColors.border),
          _StatTile(value: '$onLoan', label: 'ON LOAN'),
        ],
      ),
    );
  }

  Widget _buildContactsTile() {
    return Container(
      color: AppColors.surfaceContainer,
      margin: const EdgeInsets.only(top: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.people_outline, color: AppColors.primary, size: 20),
        ),
        title: Text('Contacts', style: AppTextStyles.bodyMed),
        subtitle: Text('See friends and the toys they own', style: AppTextStyles.labelSec),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ContactsScreen()),
        ),
      ),
    );
  }

  Future<void> _editChild([ChildModel? child]) async {
    final changed = await ChildFormSheet.show(context, child: child);
    if (!changed) return;
    try {
      final kids = await ProfileApi.getMyChildren();
      if (mounted) setState(() => _children = kids);
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    }
  }

  Widget _buildChildren() {
    return Container(
      color: AppColors.surfaceContainer,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('My Children', style: AppTextStyles.headline),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _editChild(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          if (_children.isEmpty)
            Text(
              'Add your children and their birthdays so your contacts can send them a gift.',
              style: AppTextStyles.labelSec,
            )
          else
            ..._children.map((c) => Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ChildTile(
                    child: c,
                    showVisibility: true,
                    onTap: () => _editChild(c),
                    trailing: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textMuted),
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildMyToys() {
    final toys = _filteredToys;
    return Container(
      color: AppColors.surfaceContainer,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('My Toys', style: AppTextStyles.headline),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _filterChip('All', _ToyFilter.all),
                _filterChip('Listed', _ToyFilter.listed),
                _filterChip('Not listed', _ToyFilter.unlisted),
                _filterChip('Loans', _ToyFilter.loans),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (toys.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  _toys.isEmpty ? 'No toys yet. Add your first toy!' : 'Nothing here.',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.85,
              ),
              itemCount: toys.length,
              itemBuilder: (_, i) => _ToyGridItem(
                toy: toys[i],
                me: _me,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ToyDetailScreen(toyId: toys[i].toyId),
                  ),
                ).then((_) => _load()),
              ),
            ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, _ToyFilter f) {
    final active = _filter == f;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: active,
        onSelected: (_) => setState(() => _filter = f),
        selectedColor: AppColors.primaryLight,
        labelStyle: AppTextStyles.label.copyWith(
          color: active ? AppColors.primary : AppColors.textSecondary,
        ),
        side: BorderSide(color: active ? AppColors.primary : AppColors.borderMed),
        showCheckmark: false,
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;
  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: AppTextStyles.display.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTextStyles.microUpper),
        ],
      ),
    );
  }
}

class _ToyGridItem extends StatelessWidget {
  final ToyModel toy;
  final int? me;
  final VoidCallback onTap;
  const _ToyGridItem({required this.toy, required this.me, required this.onTap});

  (String, Color, Color) get _badge {
    if (toy.isBorrowedBy(me)) return ('BORROWED', AppColors.primary, AppColors.primaryLight);
    if (toy.isOnLoan) return ('LENT OUT', AppColors.warning, AppColors.warningLight);
    if (toy.isListed) return ('LISTED', AppColors.success, AppColors.successLight);
    return ('MY TOY', AppColors.textSecondary, AppColors.border);
  }

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = _badge;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AppNetworkImage(
            imageUrl: toy.primaryImageUrl,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
        Positioned(
          top: 6,
          left: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(label, style: AppTextStyles.micro.copyWith(color: color, fontSize: 8)),
          ),
        ),
        // Name overlay
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(12),
              ),
              gradient: LinearGradient(
                colors: [Colors.transparent, Colors.black.withOpacity(0.5)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Text(
              toy.toyName,
              style: AppTextStyles.micro.copyWith(color: Colors.white),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      ),
    );
  }
}
