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
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  MediaQuery.viewInsetsOf(context).bottom + AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                              final label = switch (preset) {
                                DateFilterPreset.all => 'Tất cả',
                                DateFilterPreset.today => 'Hôm nay',
                                DateFilterPreset.thisWeek => 'Tuần này',
                                DateFilterPreset.thisMonth => 'Tháng này',
                                DateFilterPreset.thisYear => 'Năm nay',
                              };
                              return ChoiceChip(
                                label: Text(label),
                                selected: _draft.datePreset == preset,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () => _draft = _draft.copyWith(
                                    datePreset: preset,
                                    clearYear: preset != DateFilterPreset.all,
                                    clearMonth: preset != DateFilterPreset.all,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const AppGap.sm(),
                          Text('Theo Năm', style: textTheme.labelLarge),
                          const AppGap.xs(),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xxs,
                            children: [
                              ChoiceChip(
                                label: const Text('Mọi năm'),
                                selected: _draft.selectedYear == null,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () => _draft = _draft.copyWith(
                                    clearYear: true,
                                  ),
                                ),
                              ),
                              ...years.map((y) {
                                return ChoiceChip(
                                  label: Text('$y'),
                                  selected: _draft.selectedYear == y,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => setState(
                                    () => _draft = _draft.copyWith(
                                      selectedYear: y,
                                      datePreset: DateFilterPreset.all,
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                          const AppGap.sm(),
                          Text('Theo Tháng', style: textTheme.labelLarge),
                          const AppGap.xs(),
                          Wrap(
                            spacing: AppSpacing.xxs + 2,
                            runSpacing: AppSpacing.xxs,
                            children: [
                              ChoiceChip(
                                label: const Text('Mọi tháng'),
                                selected: _draft.selectedMonth == null,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () => _draft = _draft.copyWith(
                                    clearMonth: true,
                                  ),
                                ),
                              ),
                              ...List.generate(12, (idx) {
                                final m = idx + 1;
                                return ChoiceChip(
                                  label: Text('T$m'),
                                  selected: _draft.selectedMonth == m,
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) => setState(
                                    () => _draft = _draft.copyWith(
                                      selectedMonth: m,
                                      datePreset: DateFilterPreset.all,
                                    ),
                                  ),
                                );
                              }),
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
                              ChoiceChip(
                                label: const Text('Tất cả'),
                                selected: _draft.type == null,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () =>
                                      _draft = _draft.copyWith(clearType: true),
                                ),
                              ),
                              ChoiceChip(
                                label: const Text('Chi tiêu'),
                                selected: _draft.type == CashEntryType.expense,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () => _draft = _draft.copyWith(
                                    type: CashEntryType.expense,
                                  ),
                                ),
                              ),
                              ChoiceChip(
                                label: const Text('Thu nhập'),
                                selected: _draft.type == CashEntryType.income,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) => setState(
                                  () => _draft = _draft.copyWith(
                                    type: CashEntryType.income,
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
                              return FilterChip(
                                label: Text(AppColors.categoryLabel(cat)),
                                selected: selected,
                                visualDensity: VisualDensity.compact,
                                onSelected: (v) => setState(
                                  () => _draft = v
                                      ? _draft.copyWith(category: cat)
                                      : _draft.copyWith(clearCategory: true),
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
                              return FilterChip(
                                avatar: WalletAvatar(walletName: w, size: 18),
                                label: Text(w),
                                selected: selected,
                                visualDensity: VisualDensity.compact,
                                onSelected: (v) => setState(
                                  () => _draft = v
                                      ? _draft.copyWith(walletName: w)
                                      : _draft.copyWith(clearWallet: true),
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
                        ? 'Áp dụng bộ lọc'
                        : 'Áp dụng (${_draft.activeCount} tiêu chí)',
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
