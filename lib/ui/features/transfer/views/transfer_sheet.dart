import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/settings/views/category_tag_manager_screen.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/recent_transfers.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/transfer_list_item.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/transfer_route.dart';
import 'package:cash_flow/ui/features/transfer/views/widgets/wallet_picker_sheet.dart';

/// Records a move between two wallets. Returns it once saved, else null.
Future<WalletTransfer?> showTransferSheet(
  BuildContext context, {
  required SettingsViewModel viewModel,
  required CategoryTagRepository categoryTagRepository,
}) => showModalBottomSheet<WalletTransfer>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  builder: (_) => TransferSheet(
    viewModel: viewModel,
    categoryTagRepository: categoryTagRepository,
  ),
);

class TransferSheet extends StatefulWidget {
  const TransferSheet({
    super.key,
    required this.viewModel,
    required this.categoryTagRepository,
  });

  final SettingsViewModel viewModel;
  final CategoryTagRepository categoryTagRepository;

  @override
  State<TransferSheet> createState() => _TransferSheetState();
}

class _TransferSheetState extends State<TransferSheet> {
  static const _quickAmounts = [100000, 200000, 500000, 1000000];

  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  WalletItem? _from;
  WalletItem? _to;
  String? _error;
  bool _saving = false;

  List<WalletItem> get _wallets => widget.categoryTagRepository.currentWallets;

  int get _amount => CurrencyFormatter.parseVnd(_amountController.text) ?? 0;

  @override
  void initState() {
    super.initState();
    _amountController.addListener(_onAmountChanged);
    widget.categoryTagRepository.addListener(_onWalletsChanged);
    _pickDefaultRoute();
  }

  /// The last route again, or else out of the fullest wallet.
  void _pickDefaultRoute() {
    final wallets = _wallets;
    if (wallets.length < 2) return;
    final state = widget.viewModel.state;
    WalletItem? named(String? name) =>
        wallets.where((w) => w.name == name).firstOrNull;

    final last = state.transfers.firstOrNull;
    _from = named(last?.fromWallet);
    _to = named(last?.toWallet);
    if (_from != null && _to != null) return;

    final balances = state.walletBalances;
    int balanceOf(WalletItem w) => balances[w.name] ?? 0;
    _from = wallets.reduce((a, b) => balanceOf(b) > balanceOf(a) ? b : a);
    _to = wallets.firstWhere((w) => w.name != _from!.name);
  }

  @override
  void dispose() {
    widget.categoryTagRepository.removeListener(_onWalletsChanged);
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onAmountChanged() => setState(() => _error = null);

  void _setAmount(int value) {
    final text = CurrencyFormatter.formatThousands(value, separator: '.');
    _amountController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _swap() {
    HapticFeedback.selectionClick();
    final from = _from;
    setState(() {
      _from = _to;
      _to = from;
    });
  }

  Future<void> _pickWallet({required bool source}) async {
    FocusScope.of(context).unfocus();
    final current = source ? _from : _to;
    final picked = await showWalletPicker(
      context,
      title: source ? 'Chuyển từ ví nào?' : 'Chuyển sang ví nào?',
      wallets: _wallets,
      balances: widget.viewModel.state.walletBalances,
      selected: current,
    );
    if (picked == null || !mounted || picked.name == current?.name) return;
    final other = source ? _to : _from;
    // Picking the wallet on the other side means the user wants them turned.
    if (picked.name == other?.name) return _swap();
    setState(() => source ? _from = picked : _to = picked);
  }

  void _addWallet() => CategoryTagManagerScreen.openWalletEditor(
    context,
    repository: widget.categoryTagRepository,
  );

  /// A second wallet, just added from here, opens the form.
  void _onWalletsChanged() {
    if (_from == null) setState(_pickDefaultRoute);
  }

  Future<void> _save() async {
    final from = _from;
    final to = _to;
    if (_saving || from == null || to == null) return;
    if (_amount <= 0) {
      setState(() => _error = 'Vui lòng nhập số tiền lớn hơn 0.');
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final note = _noteController.text.trim();
    final transfer = WalletTransfer(
      id: 'transfer-${now.microsecondsSinceEpoch}',
      fromWallet: from.name,
      toWallet: to.name,
      amount: _amount,
      occurredAt: now,
      note: note.isEmpty ? null : note,
    );
    final result = await widget.viewModel.addTransfer(transfer);
    if (!mounted) return;
    result.when(
      ok: (_) => Navigator.of(context).pop(transfer),
      err: (_) => setState(() {
        _saving = false;
        _error = 'Chưa lưu được. Bạn thử lại nhé.';
      }),
    );
  }

  Future<void> _delete(WalletTransfer transfer) async {
    if (!await confirmDeleteTransfer(context, transfer)) return;
    final result = await widget.viewModel.deleteTransfer(transfer.id);
    if (!mounted || result.isOk) return;
    setState(() => _error = 'Chưa xoá được. Bạn thử lại nhé.');
  }

  @override
  Widget build(BuildContext context) {
    final from = _from;
    final to = _to;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CashFlowSheetHeader(
              title: 'Chuyển khoản',
              subtitle: 'Chỉ ghi sổ, không chuyển tiền thật',
            ),
            if (from == null || to == null)
              _NeedsTwoWallets(onAdd: _addWallet)
            else ...[
              Flexible(
                child: ListenableBuilder(
                  listenable: widget.viewModel,
                  builder: (context, _) {
                    final state = widget.viewModel.state;
                    final balances = state.walletBalances;
                    final fromBalance = balances[from.name] ?? 0;
                    return ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      children: [
                        TransferRoute(
                          from: from,
                          to: to,
                          fromBalance: fromBalance,
                          toBalance: balances[to.name] ?? 0,
                          amount: _amount,
                          onPickFrom: () => _pickWallet(source: true),
                          onPickTo: () => _pickWallet(source: false),
                          onSwap: _swap,
                        ),
                        const AppGap.sm(),
                        _AmountCard(
                          controller: _amountController,
                          noteController: _noteController,
                          quickAmounts: _quickAmounts,
                          available: fromBalance,
                          onPick: _setAmount,
                        ),
                        if (_amount > fromBalance) ...[
                          const AppGap.xs(),
                          _Notice(
                            'Ví ${from.name} sẽ bị âm sau lần chuyển này.',
                            color: AppColors.warningFor(context),
                          ),
                        ],
                        if (state.transfers.isNotEmpty) ...[
                          const AppGap.md(),
                          RecentTransfers(
                            transfers: state.transfers,
                            onDelete: _delete,
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              _SaveBar(
                amount: _amount,
                error: _error,
                onSave: _saving ? null : _save,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  const _AmountCard({
    required this.controller,
    required this.noteController,
    required this.quickAmounts,
    required this.available,
    required this.onPick,
  });

  final TextEditingController controller;
  final TextEditingController noteController;
  final List<int> quickAmounts;
  final int available;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        children: [
          TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              LengthLimitingTextInputFormatter(18),
              const VndThousandsInputFormatter(separator: '.'),
            ],
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              labelText: 'Số tiền chuyển',
              floatingLabelBehavior: FloatingLabelBehavior.always,
              floatingLabelAlignment: FloatingLabelAlignment.center,
              hintText: '0 ₫',
              hintStyle: textTheme.headlineMedium?.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              for (final value in quickAmounts)
                ActionChip(
                  label: Text(CurrencyFormatter.formatCompactVnd(value)),
                  onPressed: () => onPick(value),
                ),
              if (available > 0)
                ActionChip(
                  label: const Text('Tất cả'),
                  backgroundColor: AppColors.goldSoft,
                  onPressed: () => onPick(available),
                ),
            ],
          ),
          const AppGap.xs(),
          TextField(
            controller: noteController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              isDense: true,
              hintText: 'Ghi chú (tuỳ chọn)',
              prefixIcon: Icon(LucideIcons.pencil, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(LucideIcons.triangleAlert, size: 16, color: color),
        const AppGap.xs(),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.amount,
    required this.error,
    required this.onSave,
  });

  final int amount;
  final String? error;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.borderFor(context))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null) ...[
              _Notice(error!, color: AppColors.expenseFor(context)),
              const AppGap.xs(),
            ],
            FilledButton.icon(
              onPressed: onSave,
              icon: const Icon(LucideIcons.arrowLeftRight, size: 18),
              label: Text(
                amount > 0
                    ? 'Chuyển ${CurrencyFormatter.formatVnd(amount)}'
                    : 'Chuyển',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NeedsTwoWallets extends StatelessWidget {
  const _NeedsTwoWallets({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            const OcMascot(OcPose.emptyWallet),
            const AppGap.sm(),
            Text(
              'Cần ít nhất hai ví để chuyển. Bạn thêm một ví nữa nhé.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const AppGap.md(),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(LucideIcons.plus, size: 18),
              label: const Text('Thêm ví'),
            ),
          ],
        ),
      ),
    );
  }
}
