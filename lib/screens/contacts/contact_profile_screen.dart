import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../api/profile_api.dart';
import '../../models/child_model.dart';
import '../../models/toy_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/child_tile.dart';
import '../../widgets/state_widgets.dart';
import '../children/birthday_gift_screen.dart';
import '../toys/toy_detail_screen.dart';

/// Another user's profile and the toys they own that you are allowed to see.
class ContactProfileScreen extends StatefulWidget {
  final int userId;
  const ContactProfileScreen({super.key, required this.userId});

  @override
  State<ContactProfileScreen> createState() => _ContactProfileScreenState();
}

class _ContactProfileScreenState extends State<ContactProfileScreen> {
  UserModel? _user;
  List<ToyModel> _toys = [];
  List<ChildModel> _children = [];
  bool _loading = true;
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
      final results = await Future.wait([
        ProfileApi.getById(widget.userId),
        ProfileApi.getUserToys(widget.userId),
        ProfileApi.getUserChildren(widget.userId),
      ]);
      if (!mounted) return;
      setState(() {
        _user = results[0] as UserModel;
        _toys = results[1] as List<ToyModel>;
        _children = (results[2] as List<ChildModel>)
          ..sort((a, b) => a.daysUntilBirthday.compareTo(b.daysUntilBirthday));
      });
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
      appBar: AppBar(title: Text(_user?.name ?? 'Profile')),
      body: _loading
          ? const LoadingWidget()
          : _error != null
              ? ErrorWidget2(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  color: AppColors.primary,
                  child: ListView(
                    children: [
                      _buildHeader(),
                      if (_children.isNotEmpty) _buildChildren(),
                      _buildToys(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }

  Widget _buildHeader() {
    final u = _user!;
    // Email is blank for users who aren't your contacts.
    final hasEmail = u.email.isNotEmpty && u.email != 'no email';
    return Container(
      color: AppColors.surfaceContainer,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
      child: Column(
        children: [
          UserAvatar(imageUrl: u.profilePic, name: u.name, size: 84),
          const SizedBox(height: 12),
          Text(u.name, style: AppTextStyles.headline),
          if (u.address != null) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 2),
                Text(u.address!, style: AppTextStyles.bodySec),
              ],
            ),
          ],
          if (hasEmail || u.phoneNo != null) ...[
            const SizedBox(height: 6),
            Text(
              [if (u.phoneNo != null) u.phoneNo!, if (hasEmail) u.email].join('  ·  '),
              style: AppTextStyles.labelSec,
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.successLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              u.rating != null ? '${u.rating!.toStringAsFixed(1)}/10 Reliability' : 'New Member',
              style: AppTextStyles.label.copyWith(color: AppColors.success),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildren() {
    return Container(
      color: AppColors.surfaceContainer,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Children', style: AppTextStyles.headline),
          const SizedBox(height: 4),
          Text('Send a toy for their birthday.', style: AppTextStyles.labelSec),
          ..._children.map((c) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ChildTile(
                  child: c,
                  trailing: IconButton.filledTonal(
                    tooltip: 'Send a birthday gift',
                    icon: const Icon(Icons.card_giftcard_rounded),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BirthdayGiftScreen(
                          child: c,
                          parentId: widget.userId,
                          parentName: _user!.name,
                        ),
                      ),
                    ),
                  ),
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildToys() {
    final listed = _toys.where((t) => t.isListed && !t.isOnLoan).length;
    return Container(
      color: AppColors.surfaceContainer,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Their Toys', style: AppTextStyles.headline),
              const Spacer(),
              Text('${_toys.length} owned · $listed public', style: AppTextStyles.labelSec),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Tap a toy to request it or mark it as a priority.',
            style: AppTextStyles.labelSec,
          ),
          const SizedBox(height: 12),
          if (_toys.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text('No toys shared with you yet.',
                    style: TextStyle(color: AppColors.textMuted)),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.8,
              ),
              itemCount: _toys.length,
              itemBuilder: (_, i) => _ToyTile(
                toy: _toys[i],
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ToyDetailScreen(toyId: _toys[i].toyId)),
                ).then((_) => _load()),
              ),
            ),
        ],
      ),
    );
  }
}

class _ToyTile extends StatelessWidget {
  final ToyModel toy;
  final VoidCallback onTap;
  const _ToyTile({required this.toy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = toy.isOnLoan
        ? ('ON LOAN', AppColors.primary, AppColors.primaryLight)
        : toy.isListed
            ? ('PUBLIC', AppColors.success, AppColors.successLight)
            : ('PRIVATE', AppColors.textSecondary, AppColors.border);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderMed),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  AppNetworkImage(
                    imageUrl: toy.primaryImageUrl,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                      child: Text(label, style: AppTextStyles.micro.copyWith(color: color)),
                    ),
                  ),
                  if (toy.isPrioritizedByMe)
                    const Positioned(
                      top: 6,
                      right: 6,
                      child: Icon(Icons.star_rounded, color: AppColors.star, size: 22),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    toy.toyName,
                    style: AppTextStyles.bodyMed,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (toy.value != null)
                    Text(
                      Formatters.money(toy.value),
                      style: AppTextStyles.label.copyWith(color: AppColors.primary),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
