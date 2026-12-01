import 'package:flutter/material.dart';
import '../../api/exchange_requests_api.dart';
import '../../api/api_client.dart';
import '../../models/exchange_request_model.dart';
import '../../models/exchange_request_toy_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/app_snackbar.dart';
import '../../utils/formatters.dart';
import '../../utils/shared_prefs.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/decline_reason_sheet.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_card.dart';
import '../../widgets/state_widgets.dart';
import '../../widgets/status_badge.dart';
import '../contacts/contact_profile_screen.dart';
import '../toys/toy_detail_screen.dart';

class RequestDetailScreen extends StatefulWidget {
  final int requestId;
  const RequestDetailScreen({super.key, required this.requestId});

  @override
  State<RequestDetailScreen> createState() => _RequestDetailScreenState();
}

class _RequestDetailScreenState extends State<RequestDetailScreen> {
  ExchangeRequestModel? _request;
  int? _me;
  bool _loading = true;
  bool _actionLoading = false;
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
      final me = await SharedPrefs.getUserId();
      final req = await ExchangeRequestsApi.getById(widget.requestId);
      if (mounted) {
        setState(() {
          _me = me;
          _request = req;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _act(
    Future<ExchangeRequestModel> Function(int) action,
    String success, {
    bool pop = false,
  }) async {
    setState(() => _actionLoading = true);
    try {
      final updated = await action(widget.requestId);
      if (!mounted) return;
      AppSnackbar.success(context, success);
      if (pop) {
        Navigator.pop(context, true);
      } else {
        setState(() => _request = updated);
      }
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  Future<bool> _confirm(String title, String body, String action, {bool danger = false}) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Back')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action, style: TextStyle(color: danger ? AppColors.error : null)),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  Future<void> _accept() async {
    final r = _request!;
    final ok = await _confirm(
      'Accept exchange?',
      r.isTemporary
          ? 'You will swap toys until ${Formatters.dateTime(r.returnDueAt!)}. Ownership does not change.'
          : 'Ownership of the toys will be swapped. Received toys go to your toys (not listed).',
      'Accept',
    );
    if (ok) await _act(ExchangeRequestsApi.accept, 'Request accepted!');
  }

  Future<void> _cancel() async {
    final ok = await _confirm(
      'Cancel request',
      'Withdraw your exchange request?',
      'Cancel request',
      danger: true,
    );
    if (ok) await _act(ExchangeRequestsApi.decline, 'Request cancelled', pop: true);
  }

  Future<void> _decline() async {
    final reason = await DeclineReasonSheet.show(
      context,
      title: 'Decline request',
      suggestions: DeclineReasonSheet.exchangeSuggestions,
    );
    if (reason == null || !mounted) return;
    await _act(
      (id) => ExchangeRequestsApi.decline(id, reason: reason),
      'Request declined',
      pop: true,
    );
  }

  Future<void> _confirmReturn() async {
    final ok = await _confirm(
      'Confirm return',
      'Confirm that the toys have been returned to their owners? The loan ends once both of you confirm.',
      'Confirm',
    );
    if (ok) await _act(ExchangeRequestsApi.confirmReturn, 'Return confirmed');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Request Details')),
      body: _loading
          ? const LoadingWidget()
          : _error != null
              ? ErrorWidget2(message: _error!, onRetry: _load)
              : _request == null
                  ? const SizedBox()
                  : _buildBody(),
    );
  }

  Widget _buildBody() {
    final req = _request!;
    final isInitiator = req.isInitiator(_me);
    final partner = req.partnerFor(_me);

    // From the viewer's perspective: what they give and what they get.
    final myToys = isInitiator ? req.offeredToys : req.requestedToys;
    final theirToys = isInitiator ? req.requestedToys : req.offeredToys;
    final myValue = isInitiator ? req.offeredTotalValue : req.requestedTotalValue;
    final theirValue = isInitiator ? req.requestedTotalValue : req.offeredTotalValue;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            color: AppColors.primary,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildHeader(req),
                if (req.isDeclined && req.declineReason != null) ...[
                  const SizedBox(height: 16),
                  _buildDeclineReason(req),
                ],
                if (req.isTemporary) ...[
                  const SizedBox(height: 16),
                  _buildLoanPanel(req, isInitiator),
                ],
                const SizedBox(height: 20),

                Text(
                  req.isTemporary ? 'YOU WILL BORROW' : 'YOU WILL RECEIVE',
                  style: AppTextStyles.microUpper,
                ),
                const SizedBox(height: 8),
                ...theirToys.map((t) => _ToyRow(entry: t)),
                const SizedBox(height: 16),

                Text(
                  req.isTemporary ? 'YOU WILL LEND' : 'YOU WILL GIVE',
                  style: AppTextStyles.microUpper,
                ),
                const SizedBox(height: 8),
                ...myToys.map((t) => _ToyRow(entry: t)),
                const SizedBox(height: 20),

                if (partner != null) ...[
                  Text(isInitiator ? 'REQUESTED FROM' : 'REQUESTED BY', style: AppTextStyles.microUpper),
                  const SizedBox(height: 8),
                  _buildPartner(partner),
                  const SizedBox(height: 20),
                ],

                if (req.message != null && req.message!.isNotEmpty) ...[
                  Text('MESSAGE', style: AppTextStyles.microUpper),
                  const SizedBox(height: 8),
                  SectionCard(child: Text(req.message!, style: AppTextStyles.body)),
                  const SizedBox(height: 20),
                ],

                SectionCard(
                  color: AppColors.surface,
                  child: Column(
                    children: [
                      _ValueRow(label: 'Value you receive', value: theirValue),
                      const SizedBox(height: 8),
                      _ValueRow(label: 'Value you give', value: myValue, highlight: true),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        _buildActions(req, isInitiator),
      ],
    );
  }

  Widget _buildHeader(ExchangeRequestModel req) {
    return Row(
      children: [
        Icon(
          req.isTemporary ? Icons.schedule_rounded : Icons.swap_horiz_rounded,
          color: AppColors.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            req.isTemporary ? 'Temporary exchange' : 'Permanent exchange',
            style: AppTextStyles.title,
          ),
        ),
        StatusBadge(status: req.isOverdue ? 'overdue' : req.status),
      ],
    );
  }

  Widget _buildDeclineReason(ExchangeRequestModel req) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: AppColors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Reason for declining',
                  style: AppTextStyles.bodyMed.copyWith(color: AppColors.error),
                ),
                const SizedBox(height: 4),
                Text(req.declineReason!, style: AppTextStyles.body),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoanPanel(ExchangeRequestModel req, bool isInitiator) {
    final due = req.returnDueAt;
    final meConfirmed = req.returnConfirmedBy(_me);
    final partnerConfirmed =
        isInitiator ? req.returnConfirmedByReceiver : req.returnConfirmedByInitiator;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: req.isOverdue ? AppColors.errorLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: req.isOverdue ? AppColors.error : AppColors.primaryMed,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (due != null)
            _loanLine(
              Icons.event_rounded,
              req.isReturned ? 'Was due' : req.isOverdue ? 'Overdue since' : 'Return by',
              Formatters.dateTime(due),
            ),
          if (req.loanStartedAt != null)
            _loanLine(Icons.play_circle_outline, 'Started', Formatters.dateTime(req.loanStartedAt!)),
          if (req.returnedAt != null)
            _loanLine(Icons.check_circle_outline, 'Returned', Formatters.dateTime(req.returnedAt!)),
          if (req.isActiveLoan) ...[
            const Divider(height: 20),
            _confirmLine('You', meConfirmed),
            _confirmLine(req.partnerFor(_me)?.name ?? 'Partner', partnerConfirmed),
          ],
        ],
      ),
    );
  }

  Widget _loanLine(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Text('$label: ', style: AppTextStyles.bodySec),
          Expanded(child: Text(value, style: AppTextStyles.bodyMed)),
        ],
      ),
    );
  }

  Widget _confirmLine(String who, bool confirmed) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            confirmed ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 16,
            color: confirmed ? AppColors.success : AppColors.textMuted,
          ),
          const SizedBox(width: 8),
          Text(
            confirmed ? '$who confirmed the return' : '$who has not confirmed yet',
            style: AppTextStyles.bodySec,
          ),
        ],
      ),
    );
  }

  Widget _buildPartner(UserModel partner) {
    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ContactProfileScreen(userId: partner.userId)),
      ),
      child: SectionCard(
        child: Row(
          children: [
            UserAvatar(imageUrl: partner.profilePic, name: partner.name, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(partner.name, style: AppTextStyles.title),
                  if (partner.address != null)
                    Text(partner.address!, style: AppTextStyles.labelSec),
                ],
              ),
            ),
            if (partner.rating != null)
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: AppColors.star, size: 14),
                  Text(
                    partner.rating!.toStringAsFixed(1),
                    style: AppTextStyles.title.copyWith(color: AppColors.star),
                  ),
                ],
              ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(ExchangeRequestModel req, bool isInitiator) {
    Widget? content;

    if (req.isPending && !isInitiator) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: 'Accept Request',
            isLoading: _actionLoading,
            onTap: _accept,
            leading: const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Decline',
            onTap: _actionLoading ? null : _decline,
          ),
        ],
      );
    } else if (req.isPending && isInitiator) {
      content = SecondaryButton(
        label: 'Cancel Request',
        onTap: _actionLoading ? null : _cancel,
      );
    } else if (req.isActiveLoan) {
      content = req.returnConfirmedBy(_me)
          ? Text(
              'Waiting for ${req.partnerFor(_me)?.name ?? 'your partner'} to confirm the return.',
              style: AppTextStyles.labelSec,
              textAlign: TextAlign.center,
            )
          : PrimaryButton(
              label: 'Confirm Toys Returned',
              isLoading: _actionLoading,
              onTap: _confirmReturn,
              leading: const Icon(Icons.assignment_turned_in_outlined, color: Colors.white, size: 18),
            );
    }

    if (content == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(16),
      color: AppColors.surfaceContainer,
      child: SafeArea(top: false, child: content),
    );
  }
}

class _ToyRow extends StatelessWidget {
  final ExchangeRequestToyModel entry;
  const _ToyRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final toy = entry.toy;
    return GestureDetector(
      onTap: toy == null
          ? null
          : () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ToyDetailScreen(toyId: entry.toyId)),
              ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 4),
          ],
        ),
        child: Row(
          children: [
            AppNetworkImage(
              imageUrl: toy?.primaryImageUrl,
              width: 56,
              height: 56,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(toy?.toyName ?? 'Toy (removed)', style: AppTextStyles.bodyMed),
                  if (toy?.conditionStatus != null)
                    Text('Condition: ${toy!.conditionStatus}/10', style: AppTextStyles.labelSec),
                  Text(
                    'Value: ${Formatters.money(entry.effectiveValue)}',
                    style: AppTextStyles.label.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
            ),
            if (toy != null) const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

class _ValueRow extends StatelessWidget {
  final String label;
  final double value;
  final bool highlight;
  const _ValueRow({required this.label, required this.value, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(label, style: AppTextStyles.bodySec),
        const Spacer(),
        Text(
          'Rs. ${value.toStringAsFixed(2)}',
          style: AppTextStyles.title.copyWith(
            color: highlight ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
