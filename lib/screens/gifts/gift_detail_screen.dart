import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../api/gifts_api.dart';
import '../../models/gift_model.dart';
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
import '../toys/toy_detail_screen.dart';

class GiftDetailScreen extends StatefulWidget {
  final int giftId;
  const GiftDetailScreen({super.key, required this.giftId});

  @override
  State<GiftDetailScreen> createState() => _GiftDetailScreenState();
}

class _GiftDetailScreenState extends State<GiftDetailScreen> {
  GiftModel? _gift;
  int? _me;
  bool _loading = true;
  bool _busy = false;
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
      final gift = await GiftsApi.getById(widget.giftId);
      if (mounted) {
        setState(() {
          _me = me;
          _gift = gift;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _act(Future<GiftModel> Function(int) action, String success) async {
    setState(() => _busy = true);
    try {
      final g = await action(widget.giftId);
      if (!mounted) return;
      setState(() => _gift = g);
      AppSnackbar.success(context, success);
    } on ApiException catch (e) {
      if (mounted) AppSnackbar.error(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _decline() async {
    final reason = await DeclineReasonSheet.show(
      context,
      title: 'Decline gift',
      suggestions: DeclineReasonSheet.giftSuggestions,
    );
    if (reason == null || !mounted) return;
    await _act((id) => GiftsApi.decline(id, reason: reason), 'Gift declined');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(title: const Text('Gift')),
      body: _loading
          ? const LoadingWidget()
          : _error != null
              ? ErrorWidget2(message: _error!, onRetry: _load)
              : _buildBody(),
    );
  }

  Widget _buildBody() {
    final g = _gift!;
    final incoming = g.toUserId == _me;
    final other = incoming ? g.fromUser : g.toUser;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          incoming ? 'GIFT FOR YOU' : 'GIFT YOU OFFERED',
                          style: AppTextStyles.microUpper,
                        ),
                        const Spacer(),
                        StatusBadge(status: g.status),
                      ],
                    ),
                    if (g.childName != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.warningLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.cake_rounded, size: 14, color: AppColors.warning),
                            const SizedBox(width: 6),
                            Text(
                              'Birthday gift for ${g.childName}',
                              style: AppTextStyles.label.copyWith(color: AppColors.warning),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: g.toy == null
                          ? null
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ToyDetailScreen(toyId: g.toyId),
                                ),
                              ),
                      child: Row(
                        children: [
                          AppNetworkImage(
                            imageUrl: g.toy?.primaryImageUrl,
                            width: 72,
                            height: 72,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(g.toy?.toyName ?? 'Toy', style: AppTextStyles.title),
                                if (g.toy?.value != null)
                                  Text(
                                    'Est. Value: ${Formatters.money(g.toy!.value)}',
                                    style: AppTextStyles.bodySec,
                                  ),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                child: Row(
                  children: [
                    UserAvatar(imageUrl: other?.profilePic, name: other?.name, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(incoming ? 'From' : 'To', style: AppTextStyles.labelSec),
                          Text(other?.name ?? 'Member', style: AppTextStyles.title),
                        ],
                      ),
                    ),
                    Text(Formatters.relative(g.createdAt), style: AppTextStyles.labelSec),
                  ],
                ),
              ),
              if (g.message != null && g.message!.isNotEmpty) ...[
                const SizedBox(height: 16),
                SectionCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.format_quote_rounded, color: AppColors.textMuted),
                      const SizedBox(width: 8),
                      Expanded(child: Text(g.message!, style: AppTextStyles.body)),
                    ],
                  ),
                ),
              ],
              if (g.declineReason != null && g.declineReason!.isNotEmpty) ...[
                const SizedBox(height: 16),
                SectionCard(
                  color: AppColors.errorLight,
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
                            Text(g.declineReason!, style: AppTextStyles.body),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (g.isPending)
          Container(
            padding: const EdgeInsets.all(16),
            color: AppColors.surfaceContainer,
            child: SafeArea(
              top: false,
              child: incoming
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PrimaryButton(
                          label: 'Accept Gift',
                          isLoading: _busy,
                          onTap: () => _act(GiftsApi.accept, 'Gift accepted! It is now in your toys.'),
                          leading: const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
                        ),
                        const SizedBox(height: 10),
                        SecondaryButton(
                          label: 'Decline',
                          onTap: _busy ? null : _decline,
                        ),
                      ],
                    )
                  : SecondaryButton(
                      label: 'Cancel Gift',
                      onTap: _busy ? null : () => _act(GiftsApi.cancel, 'Gift cancelled'),
                    ),
            ),
          ),
      ],
    );
  }
}
