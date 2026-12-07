import 'package:flutter/material.dart';
import '../../api/api_client.dart';
import '../../api/gifts_api.dart';
import '../../api/toys_api.dart';
import '../../models/child_model.dart';
import '../../models/toy_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../utils/formatters.dart';
import '../../utils/app_snackbar.dart';
import '../../utils/shared_prefs.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/child_tile.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/state_widgets.dart';

/// Pick one of your toys and gift it for [child]'s birthday. The gift goes to
/// the child's parent ([parentId]), who accepts it like any other gift.
class BirthdayGiftScreen extends StatefulWidget {
  final ChildModel child;
  final int parentId;
  final String parentName;

  const BirthdayGiftScreen({
    super.key,
    required this.child,
    required this.parentId,
    required this.parentName,
  });

  @override
  State<BirthdayGiftScreen> createState() => _BirthdayGiftScreenState();
}

class _BirthdayGiftScreenState extends State<BirthdayGiftScreen> {
  late final TextEditingController _msgCtrl;
  List<ToyModel> _toys = [];
  int? _selectedToyId;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _msgCtrl = TextEditingController(text: 'Happy birthday, ${widget.child.name}! 🎉');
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
      final me = await SharedPrefs.getUserId();
      final toys = await ToysApi.getMyToys();
      if (!mounted) return;
      setState(() => _toys = toys.where((t) => t.ownerUserId == me && !t.isOnLoan).toList());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final toy = _toys.where((t) => t.toyId == _selectedToyId).firstOrNull;
    if (toy == null) return;
    setState(() => _sending = true);
    try {
      await GiftsApi.create(
        toyId: toy.toyId,
        toUserId: widget.parentId,
        childId: widget.child.childId,
        message: _msgCtrl.text.trim(),
      );
      if (!mounted) return;
      AppSnackbar.success(context, 'Birthday gift sent to ${widget.parentName}!');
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
      appBar: AppBar(title: const Text('Birthday Gift')),
      body: _loading
          ? const LoadingWidget()
          : _error != null
              ? ErrorWidget2(message: _error!, onRetry: _load)
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          ChildTile(child: widget.child),
                          const SizedBox(height: 6),
                          Text(
                            'The gift goes to ${widget.parentName}, who accepts it on '
                            "${widget.child.name}'s behalf.",
                            style: AppTextStyles.labelSec,
                          ),
                          const SizedBox(height: 20),
                          Text('CHOOSE ONE OF YOUR TOYS', style: AppTextStyles.microUpper),
                          const SizedBox(height: 8),
                          if (_toys.isEmpty)
                            const EmptyWidget(
                              title: 'No toys to gift',
                              subtitle: 'Add a toy first, then come back to send it.',
                              icon: Icons.toys_rounded,
                            )
                          else
                            ..._toys.map((t) => _ToyChoice(
                                  toy: t,
                                  selected: _selectedToyId == t.toyId,
                                  onTap: () => setState(() => _selectedToyId = t.toyId),
                                )),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _msgCtrl,
                            maxLines: 3,
                            maxLength: 500,
                            decoration: InputDecoration(
                              hintText: 'Add a birthday note...',
                              hintStyle: AppTextStyles.bodySec,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: AppColors.surfaceContainer,
                      child: SafeArea(
                        top: false,
                        child: PrimaryButton(
                          label: 'Send Birthday Gift',
                          isLoading: _sending,
                          onTap: _selectedToyId == null ? null : _send,
                          leading: const Icon(Icons.cake_rounded, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}

class _ToyChoice extends StatelessWidget {
  final ToyModel toy;
  final bool selected;
  final VoidCallback onTap;
  const _ToyChoice({required this.toy, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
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
            AppNetworkImage(
              imageUrl: toy.primaryImageUrl,
              width: 52,
              height: 52,
              borderRadius: BorderRadius.circular(10),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(toy.toyName, style: AppTextStyles.bodyMed),
                  if (toy.value != null)
                    Text(
                      'Est. Value: ${Formatters.money(toy.value)}',
                      style: AppTextStyles.labelSec,
                    ),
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
    );
  }
}
