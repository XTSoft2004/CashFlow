import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/app_segmented_control.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_form_parts.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';

/// Records a loan, or edits [initial]. Returns it once saved, else null.
Future<Debt?> showDebtForm(
  BuildContext context, {
  required DebtViewModel viewModel,
  required SettingsViewModel settingsViewModel,
  required CategoryTagRepository categoryTagRepository,
  DebtDirection direction = DebtDirection.lent,
  Debt? initial,
}) => showModalBottomSheet<Debt>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  builder: (_) => DebtFormSheet(
    viewModel: viewModel,
    settingsViewModel: settingsViewModel,
    categoryTagRepository: categoryTagRepository,
    direction: direction,
    initial: initial,
  ),
);

class DebtFormSheet extends StatefulWidget {
  const DebtFormSheet({
    super.key,
    required this.viewModel,
    required this.settingsViewModel,
    required this.categoryTagRepository,
    required this.direction,
    this.initial,
  });

  final DebtViewModel viewModel;
  final SettingsViewModel settingsViewModel;
  final CategoryTagRepository categoryTagRepository;
  final DebtDirection direction;
  final Debt? initial;

  @override
  State<DebtFormSheet> createState() => _DebtFormSheetState();
}

class _DebtFormSheetState extends State<DebtFormSheet> {
  static const _quickAmounts = [200000, 500000, 1000000, 5000000];

  late final _initial = widget.initial;
  late final _amount = TextEditingController();
  late final _person = TextEditingController(text: _initial?.person);
  late final _note = TextEditingController(text: _initial?.note);
  late DebtDirection _direction = _initial?.direction ?? widget.direction;
  late DateTime _startedAt = _initial?.startedAt ?? DateTime.now();
  late DateTime? _dueDate = _initial?.dueDate;
  late bool _usesWallet = _initial == null || _initial.walletName != null;
  late String _wallet = initialWalletName(
    widget.categoryTagRepository.currentWallets,
    _initial?.walletName,
  );
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (_initial != null) DebtAmountCard.setAmount(_amount, _initial.amount);
  }

  @override
  void dispose() {
    _amount.dispose();
    _person.dispose();
    _note.dispose();
    super.dispose();
  }

  String? _problem(int amount, String person) {
    if (amount <= 0) return 'Vui lòng nhập số tiền lớn hơn 0.';
    if (person.isEmpty) return 'Vui lòng nhập tên người vay hoặc cho vay.';
    final paid = _initial?.paid ?? 0;
    if (amount < paid) {
      return 'Đã trả ${CurrencyFormatter.formatVnd(paid)}, '
          'số tiền không thể nhỏ hơn.';
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    final amount = CurrencyFormatter.parseVnd(_amount.text) ?? 0;
    final person = _person.text.trim();
    final problem = _problem(amount, person);
    if (problem != null) return setState(() => _error = problem);
    setState(() {
      _error = null;
      _saving = true;
    });
    final note = _note.text.trim();
    final debt = Debt(
      id: _initial?.id ?? 'debt-${DateTime.now().microsecondsSinceEpoch}',
      person: person,
      direction: _direction,
      amount: amount,
      startedAt: _startedAt,
      dueDate: _dueDate,
      walletName: _usesWallet ? _wallet : null,
      note: note.isEmpty ? null : note,
      payments: _initial?.payments ?? const [],
    );
    final result = await widget.viewModel.saveDebt(debt);
    if (result.isOk && _dueDate != null) {
      await widget.viewModel.allowNotifications();
    }
    if (!mounted) return;
    result.when(
      ok: (_) => Navigator.of(context).pop(debt),
      err: (_) => setState(() {
        _saving = false;
        _error = 'Chưa lưu được. Bạn thử lại nhé.';
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLent = _direction == DebtDirection.lent;
    final today = DateUtils.dateOnly(DateTime.now());
    final people = widget.viewModel.state.people.take(6);
    return DebtSheetFrame(
      title: _initial == null ? 'Ghi khoản vay' : 'Sửa khoản vay',
      subtitle: 'Không tính vào thu chi',
      saveLabel: 'Lưu',
      error: _error,
      onSave: _saving ? null : _save,
      children: [
        // Payments already recorded went the other way; turning them around
        // would falsify the balances.
        if (_initial == null || _initial.payments.isEmpty) ...[
          AppSegmentedControl<DebtDirection>(
            selected: _direction,
            onChanged: (d) => setState(() => _direction = d),
            options: const [
              AppSegmentOption(
                value: DebtDirection.lent,
                label: 'Cho vay',
                icon: LucideIcons.arrowUpRight,
              ),
              AppSegmentOption(
                value: DebtDirection.borrowed,
                label: 'Đi vay',
                icon: LucideIcons.arrowDownLeft,
              ),
            ],
          ),
          const AppGap.sm(),
        ],
        DebtAmountCard(
          controller: _amount,
          label: isLent ? 'Số tiền cho vay' : 'Số tiền đi vay',
          quickAmounts: [
            for (final v in _quickAmounts)
              (label: CurrencyFormatter.formatCompactVnd(v), amount: v),
          ],
        ),
        const AppGap.sm(),
        TextField(
          controller: _person,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [LengthLimitingTextInputFormatter(60)],
          decoration: InputDecoration(
            labelText: isLent ? 'Ai vay?' : 'Vay của ai?',
            prefixIcon: const Icon(LucideIcons.user, size: 18),
          ),
        ),
        if (people.isNotEmpty) ...[
          const AppGap.xs(),
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (final name in people)
                ActionChip(
                  label: Text(name),
                  onPressed: () => _person.text = name,
                ),
            ],
          ),
        ],
        const AppGap.sm(),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Column(
            children: [
              DebtDateRow(
                icon: LucideIcons.calendar,
                label: 'Ngày vay',
                value: _startedAt,
                firstDate: DateTime(2000),
                lastDate: today,
                onChanged: (d) => setState(() => _startedAt = d),
              ),
              const Divider(height: 1),
              DebtDateRow(
                icon: LucideIcons.bell,
                label: 'Hẹn trả',
                value: _dueDate,
                emptyLabel: 'Không hẹn',
                firstDate: DateUtils.dateOnly(_startedAt),
                lastDate: DateTime(today.year + 30),
                onChanged: (d) => setState(() => _dueDate = d),
                onClear: () => setState(() => _dueDate = null),
              ),
            ],
          ),
        ),
        if (_dueDate != null) ...[
          const AppGap.xxs(),
          Text(
            'Ốc nhắc khoảng 9 giờ sáng, trước một ngày và đúng ngày hẹn.',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const AppGap.sm(),
        DebtWalletCard(
          label: isLent ? 'Trừ tiền khỏi ví' : 'Cộng tiền vào ví',
          wallets: widget.categoryTagRepository.currentWallets,
          balances: widget.settingsViewModel.state.walletBalances,
          selected: _wallet,
          enabled: _usesWallet,
          onEnabled: (v) => setState(() => _usesWallet = v),
          onSelected: (name) => setState(() => _wallet = name),
        ),
        const AppGap.sm(),
        TextField(
          controller: _note,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Ghi chú (tuỳ chọn)',
            prefixIcon: Icon(LucideIcons.pencil, size: 16),
          ),
        ),
      ],
    );
  }
}
