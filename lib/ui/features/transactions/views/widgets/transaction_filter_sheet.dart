import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';

class TransactionFilterSheet extends StatefulWidget {
  const TransactionFilterSheet({
    super.key,
    required this.initialFilter,
    required this.onApply,
    this.categoryTagRepository,
  });

  final TransactionFilter initialFilter;
  final ValueChanged<TransactionFilter> onApply;
  final CategoryTagRepository? categoryTagRepository;

  @override
  State<TransactionFilterSheet> createState() => _TransactionFilterSheetState();
}

class _TransactionFilterSheetState extends State<TransactionFilterSheet> {
  late TransactionFilter _draft;
  late final TextEditingController _searchController;
  late final TextEditingController _minAmountController;
  late final TextEditingController _maxAmountController;

  static const _fallbackCategories = [
    'Food',
    'Housing',
    'Transport',
    'Shopping',
    'Salary',
    'Other',
  ];
  static const _fallbackWallets = [
    'Tiền mặt',
    'Vietcombank',
    'Techcombank',
    'MB Bank',
    'MoMo',
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.initialFilter;
    _searchController = TextEditingController(text: _draft.searchQuery);
    _minAmountController = TextEditingController(
      text: _draft.minAmount != null
          ? CurrencyFormatter.formatThousands(_draft.minAmount!)
          : '',
    );
    _maxAmountController = TextEditingController(
      text: _draft.maxAmount != null
          ? CurrencyFormatter.formatThousands(_draft.maxAmount!)
          : '',
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }

  void _resetAll() {
    setState(() {
      _draft = const TransactionFilter();
      _searchController.clear();
      _minAmountController.clear();
      _maxAmountController.clear();
    });
  }

  String _formatDate(DateTime d) {
    final dd = d.day.toString().padLeft(2, '0');
    final mm = d.month.toString().padLeft(2, '0');
    return '$dd/$mm/${d.year}';
  }

  Future<void> _pickSingleDate({required bool isStart}) async {
    final now = DateTime.now();
    final current = isStart ? _draft.startDate : _draft.endDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: isStart ? 'Chọn từ ngày' : 'Chọn đến ngày',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
    );
    if (picked == null || !mounted) return;
    setState(() {
      var start = isStart ? picked : _draft.startDate;
      var end = isStart ? _draft.endDate : picked;
      if (start != null && end != null && start.isAfter(end)) {
        if (isStart) {
          end = start;
        } else {
          start = end;
        }
      }
      _draft = _draft.copyWith(
        startDate: start,
        endDate: end,
        datePreset: DateFilterPreset.all,
        clearYear: true,
        clearMonth: true,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final years = [now.year - 2, now.year - 1, now.year, now.year + 1];

    final categories = widget.categoryTagRepository != null &&
            widget.categoryTagRepository!.currentCategories.isNotEmpty
        ? widget.categoryTagRepository!.currentCategories
            .map((c) => c.key)
            .toList()
        : _fallbackCategories;

    final wallets = widget.categoryTagRepository != null &&
            widget.categoryTagRepository!.currentWallets.isNotEmpty
        ? widget.categoryTagRepository!.currentWallets
            .map((w) => w.name)
            .toList()
        : _fallbackWallets;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: Column(
          children: [
            CashFlowSheetHeader(
              title: 'Bộ lọc giao dịch',
              subtitle: _draft.activeCount == 0
                  ? 'Chọn năm, tháng, loại hoặc số tiền'
                  : 'Đang chọn ${_draft.activeCount} tiêu chí',
              trailing: TextButton(
                onPressed: _resetAll,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text('Đặt lại'),
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
                ),
                children: [
                    TextField(
                      controller: _searchController,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Tìm theo tiêu đề, ghi chú, vị trí, tag',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                      onChanged: (v) => setState(
                        () => _draft = _draft.copyWith(searchQuery: v),
                      ),
                    ),
                    const AppGap.sm(),
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Thời gian nhanh', style: textTheme.labelLarge),
                          const AppGap.xs(),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xxs,
                            children: DateFilterPreset.values.map((preset) {
                              return _FilterPill(
                                label: preset.label,
                                selected: _draft.datePreset == preset,
                                onTap: () => setState(
                                  () => _draft = _draft.copyWith(
                                    datePreset: preset,
                                    clearDateRange: true,
                                    clearYear: preset != DateFilterPreset.all,
                                    clearMonth: preset != DateFilterPreset.all,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const AppGap.sm(),
                          Row(
                            children: [
                              Text('Khoảng ngày', style: textTheme.labelLarge),
                              const Spacer(),
                              if (_draft.startDate != null ||
                                  _draft.endDate != null)
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _draft = _draft.copyWith(
                                      clearDateRange: true,
                                    ),
                                  ),
                                  child: Text(
                                    'Xóa ngày',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: scheme.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const AppGap.xs(),
                          Row(
                            children: [
                              Expanded(
                                child: _DatePickerBox(
                                  label: 'Từ ngày',
                                  value: _draft.startDate != null
                                      ? _formatDate(_draft.startDate!)
                                      : 'Chọn ngày',
                                  active: _draft.startDate != null,
                                  onTap: () => _pickSingleDate(isStart: true),
                                ),
                              ),
                              const AppGap.xs(),
                              Expanded(
                                child: _DatePickerBox(
                                  label: 'Đến ngày',
                                  value: _draft.endDate != null
                                      ? _formatDate(_draft.endDate!)
                                      : 'Chọn ngày',
                                  active: _draft.endDate != null,
                                  onTap: () => _pickSingleDate(isStart: false),
                                ),
                              ),
                            ],
                          ),
                          const AppGap.sm(),
                          Text('Theo Tháng / Năm', style: textTheme.labelLarge),
                          const AppGap.xs(),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<int?>(
                                  initialValue: _draft.selectedMonth,
                                  isDense: true,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    labelText: 'Tháng',
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs + 2,
                                    ),
                                  ),
                                  items: [
                                    const DropdownMenuItem<int?>(
                                      value: null,
                                      child: Text('Mọi tháng'),
                                    ),
                                    ...List.generate(12, (idx) {
                                      final m = idx + 1;
                                      return DropdownMenuItem<int?>(
                                        value: m,
                                        child: Text('Tháng $m'),
                                      );
                                    }),
                                  ],
                                  onChanged: (m) => setState(
                                    () => _draft = m == null
                                        ? _draft.copyWith(clearMonth: true)
                                        : _draft.copyWith(
                                            selectedMonth: m,
                                            datePreset: DateFilterPreset.all,
                                            clearDateRange: true,
                                          ),
                                  ),
                                ),
                              ),
                              const AppGap.xs(),
                              Expanded(
                                child: DropdownButtonFormField<int?>(
                                  initialValue: _draft.selectedYear,
                                  isDense: true,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    labelText: 'Năm',
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs + 2,
                                    ),
                                  ),
                                  items: [
                                    const DropdownMenuItem<int?>(
                                      value: null,
                                      child: Text('Mọi năm'),
                                    ),
                                    ...years.map(
                                      (y) => DropdownMenuItem<int?>(
                                        value: y,
                                        child: Text('$y'),
                                      ),
                                    ),
                                  ],
                                  onChanged: (y) => setState(
                                    () => _draft = y == null
                                        ? _draft.copyWith(clearYear: true)
                                        : _draft.copyWith(
                                            selectedYear: y,
                                            datePreset: DateFilterPreset.all,
                                            clearDateRange: true,
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const AppGap.sm(),
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Loại & Số tiền (VNĐ)', style: textTheme.labelLarge),
                          const AppGap.xs(),
                          Wrap(
                            spacing: AppSpacing.xs,
                            children: [
                              _FilterPill(
                                label: 'Tất cả',
                                selected: _draft.type == null,
                                onTap: () => setState(
                                  () =>
                                      _draft = _draft.copyWith(clearType: true),
                                ),
                              ),
                              _FilterPill(
                                label: 'Chi tiêu',
                                selected: _draft.type == CashEntryType.expense,
                                onTap: () => setState(
                                  () => _draft = _draft.copyWith(
                                    type: CashEntryType.expense,
                                  ),
                                ),
                              ),
                              _FilterPill(
                                label: 'Thu nhập',
                                selected: _draft.type == CashEntryType.income,
                                onTap: () => setState(
                                  () => _draft = _draft.copyWith(
                                    type: CashEntryType.income,
                                  ),
                                ),
                              ),
                              _FilterPill(
                                label: 'Chuyển ví',
                                selected: _draft.type == CashEntryType.transfer,
                                onTap: () => setState(
                                  () => _draft = _draft.copyWith(
                                    type: CashEntryType.transfer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const AppGap.xs(),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _minAmountController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: const [
                                    VndThousandsInputFormatter(),
                                  ],
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    labelText: 'Từ (đ)',
                                    hintText: '0',
                                  ),
                                  onChanged: (v) {
                                    final parsed =
                                        CurrencyFormatter.parseVnd(v);
                                    setState(() {
                                      _draft = parsed == null
                                          ? _draft.copyWith(clearMinAmount: true)
                                          : _draft.copyWith(minAmount: parsed);
                                    });
                                  },
                                ),
                              ),
                              const AppGap.xs(),
                              Expanded(
                                child: TextField(
                                  controller: _maxAmountController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: const [
                                    VndThousandsInputFormatter(),
                                  ],
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    labelText: 'Đến (đ)',
                                    hintText: 'Không giới hạn',
                                  ),
                                  onChanged: (v) {
                                    final parsed =
                                        CurrencyFormatter.parseVnd(v);
                                    setState(() {
                                      _draft = parsed == null
                                          ? _draft.copyWith(clearMaxAmount: true)
                                          : _draft.copyWith(maxAmount: parsed);
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const AppGap.sm(),
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Danh mục', style: textTheme.labelLarge),
                          const AppGap.xs(),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xxs,
                            children: categories.map((cat) {
                              final selected = _draft.category == cat;
                              return _FilterPill(
                                label: AppColors.categoryLabel(cat),
                                selected: selected,
                                onTap: () => setState(
                                  () => _draft = selected
                                      ? _draft.copyWith(clearCategory: true)
                                      : _draft.copyWith(category: cat),
                                ),
                              );
                            }).toList(),
                          ),
                          const AppGap.sm(),
                          Text('Ví / Ngân hàng', style: textTheme.labelLarge),
                          const AppGap.xs(),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xxs,
                            children: wallets.map((w) {
                              final selected = _draft.walletName == w;
                              return _FilterPill(
                                leading: WalletAvatar(walletName: w, size: 16),
                                label: w,
                                selected: selected,
                                onTap: () => setState(
                                  () => _draft = selected
                                      ? _draft.copyWith(clearWallet: true)
                                      : _draft.copyWith(walletName: w),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                    const AppGap.sm(),
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xxs,
                      ),
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: const Text('Chỉ hiện giao dịch có ảnh'),
                            value: _draft.onlyWithPhotos,
                            onChanged: (v) => setState(
                              () => _draft = _draft.copyWith(onlyWithPhotos: v),
                            ),
                          ),
                          const Divider(),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: const Text('Chỉ hiện giao dịch có vị trí GPS'),
                            value: _draft.onlyWithLocation,
                            onChanged: (v) => setState(
                              () =>
                                  _draft = _draft.copyWith(onlyWithLocation: v),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: scheme.surface,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(context).brightness == Brightness.light
                        ? AppColors.lightCardBorder
                        : AppColors.darkCardBorder,
                  ),
                ),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    widget.onApply(_draft);
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    _draft.activeCount == 0
                        ? 'Xác nhận lọc'
                        : 'Xác nhận lọc (${_draft.activeCount} tiêu chí)',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DatePickerBox extends StatelessWidget {
  const _DatePickerBox({
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderColor = AppColors.borderFor(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: active
              ? scheme.primary.withValues(alpha: 0.08)
              : AppColors.softSurfaceFor(context),
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: active
                ? scheme.primary.withValues(alpha: 0.5)
                : borderColor,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_rounded,
              size: 15,
              color: active ? scheme.primary : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: active ? scheme.primary : scheme.onSurface,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    ),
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

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final borderColor = AppColors.borderFor(context);
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs - 1,
        ),
        decoration: BoxDecoration(
          color: selected
              ? scheme.primary.withValues(alpha: 0.14)
              : AppColors.softSurfaceFor(context),
          borderRadius: AppRadius.chip,
          border: Border.all(
            color: selected
                ? scheme.primary.withValues(alpha: 0.5)
                : borderColor,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: selected ? scheme.primary : scheme.onSurface,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
