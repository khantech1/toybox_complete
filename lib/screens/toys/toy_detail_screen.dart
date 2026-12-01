import 'package:flutter/material.dart';
import '../../api/toys_api.dart';
import '../../api/api_client.dart';
import '../../models/ownership_history_model.dart';
import '../../models/toy_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_snackbar.dart';
import '../../utils/formatters.dart';
import '../../utils/shared_prefs.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/condition_rating_bar.dart';
import '../../widgets/exchange_type_selector.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_widgets.dart';
import '../contacts/contact_profile_screen.dart';
import '../exchange/exchange_proposal_screen.dart';
import '../gifts/gift_toy_screen.dart';
import 'edit_toy_screen.dart';

class ToyDetailScreen extends StatefulWidget {
  final int toyId;
  const ToyDetailScreen({super.key, required this.toyId});

  @override
  State<ToyDetailScreen> createState() => _ToyDetailScreenState();
}

class _ToyDetailScreenState extends State<ToyDetailScreen> {
  ToyModel? _toy;
  List<OwnershipHistoryModel> _history = [];
  int? _me;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  bool get _isOwner => _toy != null && _toy!.ownerUserId == _me;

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
      final toy = await ToysApi.getById(widget.toyId);
      List<OwnershipHistoryModel> history = [];
      try {
        history = await ToysApi.getHistory(widget.toyId);
      } on ApiException {
        // History is supplementary; don't fail the page.
      }
      if (mounted) {
        setState(() {
          _me = me;
          _toy = toy;
          _history = history;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (success != null && mounted) AppSnackbar.success(context, success);
      await _load();
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleListing() => _run(
        () => ToysApi.setListing(_toy!.toyId, !_toy!.isListed),
        success: _toy!.isListed ? 'Toy removed from exchange' : 'Toy listed for exchange',
      );

  Future<void> _togglePriority() => _run(
        () => _toy!.isPrioritizedByMe
            ? ToysApi.removePriority(_toy!.toyId)
            : ToysApi.addPriority(_toy!.toyId),
        success: _toy!.isPrioritizedByMe
            ? 'Removed from your priorities'
            : "Added to priorities. We'll notify you when it's listed.",
      );

  Future<void> _openGift() async {
    final sent = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => GiftToyScreen(toy: _toy!)),
    );
    if (sent == true) _load();
  }

  Future<void> _openEdit() async {
    final r = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditToyScreen(toy: _toy!)),
    );
    if (!mounted) return;
    if (r == 'deleted') {
      Navigator.pop(context, true);
    } else if (r == true) {
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _circleButton(
          Icons.arrow_back_ios_rounded,
          () => Navigator.pop(context),
        ),
        actions: [
          if (_isOwner && !_toy!.isOnLoan)
            _circleButton(Icons.edit_outlined, _openEdit),
        ],
      ),
      body: _loading
          ? const LoadingWidget()
          : _error != null
              ? ErrorWidget2(message: _error!, onRetry: _load)
              : _toy == null
                  ? const SizedBox()
                  : _buildBody(),
    );
  }

  Widget _circleButton(IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        shape: BoxShape.circle,
      ),
      child: IconButton(
        icon: Icon(icon, size: 18, color: AppColors.textPrimary),
        onPressed: onTap,
      ),
    );
  }

  Widget _buildBody() {
    final toy = _toy!;
    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: AppColors.primary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildImages(toy),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLoanBanner(toy),
                        _buildInfoCard(toy),
                        const SizedBox(height: 16),
                        _buildTrustCard(toy),
                        if (_history.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildHistory(),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        _buildActions(toy),
      ],
    );
  }

  Widget _buildImages(ToyModel toy) {
    return SizedBox(
      height: 300,
      child: toy.images.isEmpty
          ? const AppNetworkImage(
              imageUrl: null,
              height: 300,
              width: double.infinity,
              fallbackIcon: Icons.toys_rounded,
            )
          : PageView.builder(
              itemCount: toy.images.length,
              itemBuilder: (context, index) => AppNetworkImage(
                imageUrl: toy.images[index].imageUrl,
                height: 300,
                width: double.infinity,
                fallbackIcon: Icons.toys_rounded,
              ),
            ),
    );
  }

  Widget _buildLoanBanner(ToyModel toy) {
    if (!toy.isOnLoan) return const SizedBox.shrink();

    final borrowedByMe = toy.isBorrowedBy(_me);
    final text = borrowedByMe
        ? "You're borrowing this toy from ${toy.owner?.name ?? 'its owner'}."
        : _isOwner
            ? 'On loan to ${toy.currentHolder?.name ?? 'another member'} (temporary exchange).'
            : 'Currently on loan in a temporary exchange.';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryMed),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule_rounded, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodyMed.copyWith(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(ToyModel toy) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(toy.toyName, style: AppTextStyles.headline)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    toy.value != null ? Formatters.money(toy.value) : 'N/A',
                    style: AppTextStyles.headline.copyWith(color: AppColors.primary),
                  ),
                  Text('EST. VALUE', style: AppTextStyles.microUpper),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (toy.owner != null)
            InkWell(
              onTap: _isOwner
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ContactProfileScreen(userId: toy.ownerUserId),
                        ),
                      ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    UserAvatar(
                      imageUrl: toy.owner!.profilePic,
                      name: toy.owner!.name,
                      size: 22,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isOwner ? 'You own this toy' : toy.owner!.name,
                      style: AppTextStyles.bodySec.copyWith(
                        color: _isOwner ? AppColors.textSecondary : AppColors.primary,
                      ),
                    ),
                    if (!_isOwner)
                      const Icon(Icons.chevron_right, size: 16, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (toy.category != null)
                _tag(Icons.category_outlined, toy.category!.categoryName),
              if (_isOwner)
                toy.isListed
                    ? _tag(Icons.storefront_outlined, 'Listed for exchange',
                        color: AppColors.success, bg: AppColors.successLight)
                    : _tag(Icons.inventory_2_outlined, 'In my toys (not listed)',
                        color: AppColors.textSecondary, bg: AppColors.border),
              if (toy.isListed)
                _tag(
                  ToyExchangeTypes.icon(toy.exchangeType),
                  switch (toy.exchangeType) {
                    ToyExchangeTypes.permanent => 'Permanent exchange only',
                    ToyExchangeTypes.temporary => 'Temporary exchange only',
                    _ => 'Permanent or temporary exchange',
                  },
                ),
              if (toy.priorityCount > 0)
                _tag(
                  Icons.star_rounded,
                  '${toy.priorityCount} ${toy.priorityCount == 1 ? 'person wants' : 'people want'} this',
                  color: AppColors.warning,
                  bg: AppColors.warningLight,
                ),
            ],
          ),
          if (toy.desiredCategory != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.swap_horiz, color: AppColors.primary, size: 18),
                const SizedBox(width: 6),
                Text('Expected Exchange', style: AppTextStyles.bodyMed),
              ],
            ),
            const SizedBox(height: 4),
            Text(toy.desiredCategory!.categoryName, style: AppTextStyles.bodySec),
          ],
          if (toy.toyDescription != null && toy.toyDescription!.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('About', style: AppTextStyles.bodyMed),
            const SizedBox(height: 6),
            Text(toy.toyDescription!, style: AppTextStyles.bodySec),
          ],
        ],
      ),
    );
  }

  Widget _buildTrustCard(ToyModel toy) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text('Trust & Quality', style: AppTextStyles.bodyMed),
            ],
          ),
          const SizedBox(height: 16),
          ConditionRatingBar(
            label: 'TOY CONDITION RATING',
            value: (toy.conditionStatus ?? 0).toDouble(),
          ),
          const SizedBox(height: 16),
          ConditionRatingBar(
            label: 'MEMBER RELIABILITY',
            value: (toy.owner?.rating ?? 0).toDouble(),
          ),
        ],
      ),
    );
  }

  Widget _buildHistory() {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history_rounded, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Text('Ownership History', style: AppTextStyles.bodyMed),
            ],
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _history.length; i++)
            _HistoryRow(entry: _history[i], isLast: i == _history.length - 1),
        ],
      ),
    );
  }

  Widget _buildActions(ToyModel toy) {
    final List<Widget> children;

    if (_isOwner) {
      if (toy.isOnLoan) {
        children = [
          Text(
            'Listing and gifting are unavailable while this toy is on loan.',
            style: AppTextStyles.labelSec,
            textAlign: TextAlign.center,
          ),
        ];
      } else {
        children = [
          if (toy.hasPendingGift)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'A gift for this toy is pending. See Requests → Gifts.',
                style: AppTextStyles.labelSec,
                textAlign: TextAlign.center,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: _busy || toy.hasPendingGift ? null : _toggleListing,
                    icon: Icon(
                      toy.isListed ? Icons.visibility_off_outlined : Icons.storefront_outlined,
                      size: 18,
                    ),
                    label: Text(toy.isListed ? 'Unlist' : 'List for Exchange'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'Gift',
                  onTap: _busy || toy.hasPendingGift ? null : _openGift,
                  leading: const Icon(
                    Icons.card_giftcard_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
            ],
          ),
        ];
      }
    } else if (toy.isBorrowedBy(_me)) {
      children = [
        Text(
          'Return this toy and confirm in Requests → Loans.',
          style: AppTextStyles.labelSec,
          textAlign: TextAlign.center,
        ),
      ];
    } else {
      final canExchange = toy.isListed && !toy.isOnLoan;
      children = [
        Row(
          children: [
            SizedBox(
              width: 52,
              height: 52,
              child: OutlinedButton(
                onPressed: _busy ? null : _togglePriority,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.zero,
                  side: BorderSide(
                    color: toy.isPrioritizedByMe ? AppColors.star : AppColors.borderMed,
                  ),
                  backgroundColor:
                      toy.isPrioritizedByMe ? AppColors.warningLight : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Icon(
                  toy.isPrioritizedByMe ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: toy.isPrioritizedByMe ? AppColors.star : AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: canExchange
                  ? PrimaryButton(
                      label: 'Request Exchange',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ExchangeProposalScreen(requestedToy: toy),
                        ),
                      ),
                      trailing: const Icon(Icons.swap_horiz, color: Colors.white, size: 20),
                    )
                  : Text(
                      toy.isPrioritizedByMe
                          ? "Not listed yet. You'll be notified when it is."
                          : 'Not listed for exchange. Tap ☆ to get notified when it is.',
                      style: AppTextStyles.labelSec,
                    ),
            ),
          ],
        ),
      ];
    }

    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }

  Widget _tag(IconData icon, String label, {Color? color, Color? bg}) {
    final c = color ?? AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg ?? AppColors.primaryLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: c),
          const SizedBox(width: 4),
          Text(label, style: AppTextStyles.label.copyWith(color: c)),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final OwnershipHistoryModel entry;
  final bool isLast;
  const _HistoryRow({required this.entry, required this.isLast});

  String get _label {
    final name = entry.user?.name ?? 'A member';
    switch (entry.type) {
      case 'created':
        return '$name added this toy';
      case 'exchange':
        return '$name received it in an exchange';
      case 'gift':
        return '$name received it as a gift';
      case 'loan':
        return '$name borrowed it (temporary exchange)';
      default:
        return name;
    }
  }

  IconData get _icon {
    switch (entry.type) {
      case 'exchange':
        return Icons.swap_horiz_rounded;
      case 'gift':
        return Icons.card_giftcard_rounded;
      case 'loan':
        return Icons.schedule_rounded;
      default:
        return Icons.add_circle_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final period = entry.endedAt == null
        ? '${Formatters.date(entry.startedAt)} → ${entry.isLoan ? 'now' : 'current owner'}'
        : '${Formatters.date(entry.startedAt)} → ${Formatters.date(entry.endedAt!)}';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: entry.isCurrent ? AppColors.primary : AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _icon,
                    size: 15,
                    color: entry.isCurrent ? Colors.white : AppColors.primary,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(width: 2, color: AppColors.primaryMed),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16, top: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_label, style: AppTextStyles.bodyMed),
                  const SizedBox(height: 2),
                  Text(period, style: AppTextStyles.labelSec),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
