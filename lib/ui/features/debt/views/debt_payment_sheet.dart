import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_form_parts.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_labels.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';

/// Records a repayment of [debt]. Returns it once saved, else null.
Future<DebtPayment?> showDebtPaymentSheet(
  BuildContext context, {
  required Debt debt,
  required DebtViewModel viewModel,
  required SettingsViewModel settingsViewModel,
  required CategoryTagRepository categoryTagRepository,
}) => showModalBottomSheet<DebtPayment>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  builder: (_) => _DebtPaymentSheet(
    debt: debt,
    viewModel: viewModel,
    settingsViewModel: settingsViewModel,
    categoryTagRepository: categoryTagRepository,
  ),
);

class _DebtPaymentSheet extends StatefulWidget {
  const _DebtPaymentSheet({
    required this.debt,
    required this.viewModel,
    required this.settingsViewModel,
    required this.categoryTagRepository,
  });

  final Debt debt;
  final DebtViewModel viewModel;
  final SettingsViewModel settingsViewModel;
  final CategoryTagRepository categoryTagRepository;

  @override
  State<_DebtPaymentSheet> createState() => _DebtPaymentSheetState();
}

class _DebtPaymentSheetState extends State<_DebtPaymentSheet> {
  final _amount = TextEditingController();
  late final String? _lastWallet = widget.debt.payments.isEmpty
      ? widget.debt.walletName
      : widget.debt.payments.first.walletName;
  late bool _usesWallet = _lastWallet != null;
  late String _wallet = initialWalletName(
    widget.categoryTagRepository.currentWallets,
    _lastWallet,
  );
  DateTime _paidAt = DateTime.now();
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    DebtAmountCard.setAmount(_amount, widget.debt.remaining);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = CurrencyFormatter.parseVnd(_amount.text) ?? 0;
    final remaining = widget.debt.remaining;
    if (amount <= 0 || amount > remaining) {
      return setState(
        () => _error = amount <= 0
            ? 'Vui lòng nhập số tiền lớn hơn 0.'
            : 'Chỉ còn ${CurrencyFormatter.formatVnd(remaining)} phải trả.',
      );
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final payment = DebtPayment(
      id: 'payment-${DateTime.now().microsecondsSinceEpoch}',
      amount: amount,
      paidAt: _paidAt,
      walletName: _usesWallet ? _wallet : null,
    );
    final result = await widget.viewModel.addPayment(widget.debt.id, payment);
    if (!mounted) return;
    result.when(
      ok: (_) => Navigator.of(context).pop(payment),
      err: (_) => setState(() {
        _saving = false;
        _error = 'Chưa lưu được. Bạn thử lại nhé.';
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final debt = widget.debt;
    final half = debt.remaining ~/ 2;
    return DebtSheetFrame(
      title: debt.isLent ? '${debt.person} trả bạn' : 'Bạn trả ${debt.person}',
      subtitle: 'Còn ${CurrencyFormatter.formatVnd(debt.remaining)}',
      saveLabel: 'Ghi lần trả',
      error: _error,
      onSave: _saving ? null : _save,
      children: [
        DebtAmountCard(
          controller: _amount,
          label: 'Số tiền trả lần này',
          quickAmounts: [
            if (half > 0) (label: 'Một nửa', amount: half),
            (label: 'Trả hết', amount: debt.remaining),
          ],
        ),
        const AppGap.sm(),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: DebtDateRow(
            icon: LucideIcons.calendar,
            label: 'Ngày trả',
            value: _paidAt,
            firstDate: DateUtils.dateOnly(debt.startedAt),
            lastDate: DateTime.now(),
            onChanged: (d) => setState(() => _paidAt = d),
          ),
        ),
        const AppGap.sm(),
        DebtWalletCard(
          label: debt.isLent ? 'Cộng tiền vào ví' : 'Trừ tiền khỏi ví',
          wallets: widget.categoryTagRepository.currentWallets,
          balances: widget.settingsViewModel.state.walletBalances,
          selected: _wallet,
          enabled: _usesWallet,
          onEnabled: (v) => setState(() => _usesWallet = v),
          onSelected: (name) => setState(() => _wallet = name),
        ),
      ],
    );
  }
}
