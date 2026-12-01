import 'package:flutter/material.dart';
import 'package:toybox/utils/shared_prefs.dart';
import '../../api/exchange_requests_api.dart';
import '../../api/gifts_api.dart';
import '../../api/api_client.dart';
import '../../models/exchange_request_model.dart';
import '../../models/gift_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/state_widgets.dart';
import '../../widgets/status_badge.dart';
import '../gifts/gift_detail_screen.dart';
import 'request_detail_screen.dart';
import 'rate_member_sheet.dart';

class RequestsScreen extends StatefulWidget {
  const RequestsScreen({super.key});

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  List<ExchangeRequestModel> _incoming = [];
  List<ExchangeRequestModel> _outgoing = [];
  List<ExchangeRequestModel> _loans = [];
  List<ExchangeRequestModel> _completed = [];
  List<GiftModel> _gifts = [];
  int? _me;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final me = await SharedPrefs.getUserId();
      final results = await Future.wait([
        ExchangeRequestsApi.getAll(status: 'pending', direction: 'incoming'),
        ExchangeRequestsApi.getAll(status: 'pending', direction: 'outgoing'),
        ExchangeRequestsApi.getAll(status: 'active_loan'),
        ExchangeRequestsApi.getAll(status: 'completed,returned'),
        GiftsApi.getAll(),
      ]);
      if (mounted) {
        setState(() {
          _me = me;
          _incoming = results[0] as List<ExchangeRequestModel>;
          _outgoing = results[1] as List<ExchangeRequestModel>;
          _loans = results[2] as List<ExchangeRequestModel>;
          _completed = results[3] as List<ExchangeRequestModel>;
          _gifts = results[4] as List<GiftModel>;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openRequest(ExchangeRequestModel r) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RequestDetailScreen(requestId: r.requestId)),
    );
    _loadAll();
  }

  Future<void> _openGift(GiftModel g) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GiftDetailScreen(giftId: g.giftId)),
    );
    _loadAll();
  }

  Widget _tab(String label, int count) {
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (count > 0) ...[
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$count', style: AppTextStyles.micro.copyWith(color: Colors.white)),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingGifts = _gifts.where((g) => g.isPending && g.toUserId == _me).length;
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text('Requests'),
        actions: const [NotificationBell()],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicator: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4),
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          dividerColor: Colors.transparent,
          labelStyle: AppTextStyles.bodyMed,
          unselectedLabelStyle: AppTextStyles.bodySec,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textMuted,
          tabs: [
            _tab('Pending', _incoming.length),
            _tab('Loans', _loans.length),
            _tab('Completed', 0),
            _tab('Gifts', pendingGifts),
          ],
        ),
      ),
      body: _loading
          ? const LoadingWidget()
          : _error != null
              ? ErrorWidget2(message: _error!, onRetry: _loadAll)
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _buildPending(),
                    _buildLoans(),
                    _buildCompleted(),
                    _buildGifts(),
                  ],
                ),
    );
  }

  Widget _refreshable(List<Widget> children, Widget empty) {
    return RefreshIndicator(
      onRefresh: _loadAll,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: children.isEmpty ? [const SizedBox(height: 80), empty] : children,
      ),
    );
  }

  Widget _sectionHeader(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8, top: 4),
        child: Text(text, style: AppTextStyles.microUpper),
      );

  Widget _buildPending() {
    return _refreshable(
      [
        if (_incoming.isNotEmpty) _sectionHeader('RECEIVED'),
        ..._incoming.map((r) => _RequestTile(request: r, me: _me, onTap: () => _openRequest(r))),
        if (_outgoing.isNotEmpty) ...[
          const SizedBox(height: 8),
          _sectionHeader('SENT'),
          ..._outgoing.map((r) => _RequestTile(request: r, me: _me, onTap: () => _openRequest(r))),
        ],
      ],
      const EmptyWidget(
        title: 'No pending requests',
        subtitle: 'Requests you send or receive appear here',
        icon: Icons.swap_horiz_rounded,
      ),
    );
  }

  Widget _buildLoans() {
    return _refreshable(
      _loans.map((r) => _RequestTile(request: r, me: _me, onTap: () => _openRequest(r))).toList(),
      const EmptyWidget(
        title: 'No active loans',
        subtitle: 'Temporary exchanges in progress appear here',
        icon: Icons.schedule_rounded,
      ),
    );
  }

  Widget _buildCompleted() {
    return _refreshable(
      _completed
          .map((r) => _RequestTile(
                request: r,
                me: _me,
                onTap: () => _openRequest(r),
                footer: PrimaryButton(
                  label: 'Rate Member',
                  height: 44,
                  onTap: () => _showRateSheet(r),
                ),
              ))
          .toList(),
      const EmptyWidget(
        title: 'No completed exchanges yet',
        subtitle: 'Completed exchanges and returned loans appear here',
        icon: Icons.check_circle_outline,
      ),
    );
  }

  Widget _buildGifts() {
    final incomingPending = _gifts.where((g) => g.isPending && g.toUserId == _me).toList();
    final rest = _gifts.where((g) => !incomingPending.contains(g)).toList();
    return _refreshable(
      [
        if (incomingPending.isNotEmpty) _sectionHeader('WAITING FOR YOU'),
        ...incomingPending.map((g) => _GiftTile(gift: g, me: _me, onTap: () => _openGift(g))),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 8),
          _sectionHeader('ALL GIFTS'),
          ...rest.map((g) => _GiftTile(gift: g, me: _me, onTap: () => _openGift(g))),
        ],
      ],
      const EmptyWidget(
        title: 'No gifts yet',
        subtitle: 'Gift a toy from its detail page to a contact',
        icon: Icons.card_giftcard_rounded,
      ),
    );
  }

  void _showRateSheet(ExchangeRequestModel request) {
    final partner = request.partnerFor(_me);
    if (partner == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RateMemberSheet(
        requestId: request.requestId,
        revieweeUserId: partner.userId,
        partnerName: partner.name,
        partnerImageUrl: partner.profilePic,
      ),
    );
  }
}

// ── Tiles ─────────────────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  const _Card({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  final ExchangeRequestModel request;
  final int? me;
  final VoidCallback onTap;
  final Widget? footer;

  const _RequestTile({required this.request, required this.me, required this.onTap, this.footer});

  @override
  Widget build(BuildContext context) {
    final isInitiator = request.isInitiator(me);
    final partner = request.partnerFor(me);
    // Show the toy the viewer gets.
    final shown = (isInitiator ? request.requestedToys : request.offeredToys);
    final toy = shown.firstOrNull?.toy;
    final extra = shown.length > 1 ? ' +${shown.length - 1} more' : '';

    final subtitle = request.isActiveLoan && request.returnDueAt != null
        ? 'Return by ${Formatters.dateTime(request.returnDueAt!)}'
        : isInitiator
            ? 'You requested from ${partner?.name ?? 'a member'}'
            : 'Requested by ${partner?.name ?? 'a member'}';

    return _Card(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              AppNetworkImage(
                imageUrl: toy?.primaryImageUrl,
                width: 64,
                height: 64,
                borderRadius: BorderRadius.circular(10),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${toy?.toyName ?? 'Exchange'}$extra',
                            style: AppTextStyles.bodyMed,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StatusBadge(status: request.isOverdue ? 'overdue' : request.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (request.isTemporary) ...[
                          const Icon(Icons.schedule_rounded, size: 12, color: AppColors.primary),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            subtitle,
                            style: AppTextStyles.labelSec,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Offer ${Formatters.money(request.offeredTotalValue)} ↔ '
                      'Request ${Formatters.money(request.requestedTotalValue)}',
                      style: AppTextStyles.labelSec,
                    ),
                    if (request.isDeclined && request.declineReason != null)
                      Text(
                        'Reason: ${request.declineReason}',
                        style: AppTextStyles.labelSec.copyWith(color: AppColors.error),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
          if (footer != null) ...[const SizedBox(height: 12), footer!],
        ],
      ),
    );
  }
}

class _GiftTile extends StatelessWidget {
  final GiftModel gift;
  final int? me;
  final VoidCallback onTap;
  const _GiftTile({required this.gift, required this.me, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final incoming = gift.toUserId == me;
    final other = incoming ? gift.fromUser : gift.toUser;
    return _Card(
      onTap: onTap,
      child: Row(
        children: [
          AppNetworkImage(
            imageUrl: gift.toy?.primaryImageUrl,
            width: 56,
            height: 56,
            borderRadius: BorderRadius.circular(10),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        gift.toy?.toyName ?? 'Toy',
                        style: AppTextStyles.bodyMed,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    StatusBadge(status: gift.status),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      incoming ? Icons.call_received_rounded : Icons.call_made_rounded,
                      size: 12,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        (incoming
                                ? 'From ${other?.name ?? 'a member'}'
                                : 'To ${other?.name ?? 'a member'}') +
                            (gift.childName != null ? ' · 🎂 for ${gift.childName}' : ''),
                        style: AppTextStyles.labelSec,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const Spacer(),
                    Text(Formatters.relative(gift.createdAt), style: AppTextStyles.labelSec),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
