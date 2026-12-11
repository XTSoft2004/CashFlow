import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/metric_tile.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';
import 'package:cash_flow/ui/features/analytics/views/widgets/category_donut_chart.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
  });

  final AnalyticsViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  static final Listenable _noopListenable = ChangeNotifier();
  @override
  void initState() {
    super.initState();
    Future.microtask(widget.viewModel.load);
  }

  void _openAddBudgetDialog({BudgetLimit? existing}) {
    final amountController = TextEditingController(
      text: CurrencyFormatter.formatThousands(
        existing?.limitAmount ?? 3000000,
      ),
    );
    String? selectedCategory = existing?.category;
    final repoCategories =
        widget.categoryTagRepository?.currentCategories
            .map((c) => c.key)
            .where((k) => k.toLowerCase() != 'salary')
            .toList() ??
        ['Food', 'Housing', 'Transport', 'Shopping', 'Other'];
    if (selectedCategory != null && !repoCategories.contains(selectedCategory)) {
      repoCategories.add(selectedCategory);
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing != null ? 'Sửa hạn mức chi tiêu' : 'Đặt hạn mức chi tiêu'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String?>(
              initialValue: selectedCategory,
              decoration: const InputDecoration(labelText: 'Danh mục'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Tổng chi tháng'),
                ),
                ...repoCategories.map(
                  (c) => DropdownMenuItem<String?>(
                    value: c,
                    child: Text(AppColors.categoryLabel(c)),
                  ),
                ),
              ],
              onChanged: (v) => selectedCategory = v,
            ),
            const AppGap.sm(),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              inputFormatters: const [VndThousandsInputFormatter()],
              decoration: const InputDecoration(
                labelText: 'Hạn mức (VNĐ)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () {
              final val = CurrencyFormatter.parseVnd(amountController.text);
              if (val != null && val > 0) {
                widget.viewModel.saveBudget(
                  BudgetLimit(
                    id: existing?.id ??
                        'budget-${(selectedCategory ?? 'monthly').toLowerCase()}',
                    category: selectedCategory,
                    limitAmount: val,
                  ),
                );
              }
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CashFlowHeader(
        title: 'Thống kê & Hạn mức',
        subtitle: 'Phân tích chi tiêu theo danh mục',
        actions: [
          CashFlowHeaderAction(
            icon: Icons.add_alert_outlined,
            tooltip: 'Thêm hạn mức',
            onPressed: _openAddBudgetDialog,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;
          final breakdown = state.expenseByCategory;
          final countsByCategory = state.expenseCountByCategory;
          final totalExpense = state.totalExpense;
          final netBalance = state.netBalance;
          final savingsPct = (state.savingsRate * 100).round();

          final isLight = Theme.of(context).brightness == Brightness.light;
          final scheme = Theme.of(context).colorScheme;
          final softBg = isLight
              ? AppColors.lightSoftSurface
              : AppColors.darkSoftSurface;
          final borderColor = isLight
              ? AppColors.lightCardBorder
              : AppColors.darkCardBorder;

          final filterBar = Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.xs,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: AppCard(
              padding: const EdgeInsets.all(AppSpacing.xs + 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: softBg,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: borderColor),
                    ),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: DateFilterPreset.values.map((preset) {
                          final label = switch (preset) {
                            DateFilterPreset.all => 'Tất cả',
                            DateFilterPreset.today => 'Hôm nay',
                            DateFilterPreset.thisWeek => 'Tuần này',
                            DateFilterPreset.thisMonth => 'Tháng này',
                            DateFilterPreset.thisYear => 'Năm nay',
                          };
                          final selected = state.filter.datePreset == preset;
                          return Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: InkWell(
                              onTap: () => widget.viewModel.updateFilter(
                                state.filter.copyWith(datePreset: preset),
                              ),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              child: AnimatedContainer(
                                duration: AppDurations.fast,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? (isLight
                                            ? AppColors.lightCard
                                            : AppColors.darkCard)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.sm,
                                  ),
                                  border: Border.all(
                                    color: selected
                                        ? scheme.primary.withValues(alpha: 0.4)
                                        : Colors.transparent,
                                  ),
                                  boxShadow: selected
                                      ? AppShadows.subtle(isLight)
                                      : null,
                                ),
                                child: Text(
                                  label,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        color: selected
                                            ? scheme.primary
                                            : scheme.onSurfaceVariant,
                                        fontWeight: selected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                      ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const AppGap.xs(),
                  AnimatedBuilder(
                    animation: widget.categoryTagRepository ?? _noopListenable,
                    builder: (context, _) {
                      final existingWallets =
                          widget.categoryTagRepository?.currentWallets ??
                          InMemoryCategoryTagRepository.defaultWallets;
                      final walletOptions = [
                        null,
                        ...existingWallets.map((w) => w.name),
                      ];
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: walletOptions.map((wallet) {
                            final selected = state.filter.walletName == wallet;
                            return Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: InkWell(
                                onTap: () => widget.viewModel.updateFilter(
                                  wallet == null
                                      ? state.filter.copyWith(clearWallet: true)
                                      : state.filter.copyWith(
                                          walletName: wallet,
                                        ),
                                ),
                                borderRadius: AppRadius.chip,
                                child: AnimatedContainer(
                                  duration: AppDurations.fast,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? scheme.primary.withValues(
                                            alpha: isLight ? 0.12 : 0.22,
                                          )
                                        : softBg,
                                    borderRadius: AppRadius.chip,
                                    border: Border.all(
                                      color: selected
                                          ? scheme.primary
                                          : borderColor,
                                      width: selected ? 1.4 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (wallet != null) ...[
                                        WalletAvatar(
                                          walletName: wallet,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 5),
                                      ] else ...[
                                        Icon(
                                          Icons.account_balance_wallet_outlined,
                                          size: 14,
                                          color: selected
                                              ? scheme.primary
                                              : scheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 5),
                                      ],
                                      Text(
                                        wallet ?? 'Tất cả ví',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: selected
                                                  ? scheme.primary
                                                  : scheme.onSurface,
                                              fontWeight: selected
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          );

          final scrollableBody = RefreshIndicator(
            onRefresh: widget.viewModel.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.md,
              ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: MetricTile(
                        label: 'Tổng thu',
                        value: CurrencyFormatter.formatVnd(state.totalIncome),
                        valueColor: AppColors.incomeFor(context),
                        icon: Icons.south_west_rounded,
                      ),
                    ),
                  ),
                  const AppGap.xs(),
                  Expanded(
                    child: AppCard(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: MetricTile(
                        label: 'Tổng chi',
                        value: CurrencyFormatter.formatVnd(totalExpense),
                        valueColor: AppColors.expenseFor(context),
                        icon: Icons.north_east_rounded,
                      ),
                    ),
                  ),
                ],
              ),
              const AppGap.xs(),
              AppCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs + 2,
                ),
                child: IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _AnalyticsMiniStat(
                          label: 'Chênh lệch',
                          value:
                              '${netBalance >= 0 ? '+' : ''}${CurrencyFormatter.formatVnd(netBalance)}',
                          valueColor: netBalance >= 0
                              ? AppColors.incomeFor(context)
                              : AppColors.expenseFor(context),
                        ),
                      ),
                      VerticalDivider(width: 1, color: borderColor),
                      Expanded(
                        child: _AnalyticsMiniStat(
                          label: 'Tiết kiệm',
                          value: state.totalIncome > 0 ? '$savingsPct%' : '—',
                          valueColor: savingsPct >= 20
                              ? AppColors.incomeFor(context)
                              : scheme.onSurface,
                        ),
                      ),
                      VerticalDivider(width: 1, color: borderColor),
                      Expanded(
                        child: _AnalyticsMiniStat(
                          label: 'Giao dịch',
                          value: '${state.filteredCount} GD',
                          valueColor: scheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const AppGap.md(),
              const SectionHeader(title: 'Tỷ trọng chi tiêu theo danh mục'),
              const AppGap.xs(),
              if (breakdown.isEmpty)
                const AppCard(child: Text('Chưa có dữ liệu chi tiêu.'))
              else
                AppCard(
                  child: Column(
                    children: [
                      CategoryDonutChart(
                        breakdown: breakdown,
                        totalExpense: totalExpense,
                      ),
                      const AppGap.md(),
                      ...breakdown.entries.map((entry) {
                        final ratio = totalExpense > 0
                            ? entry.value / totalExpense
                            : 0.0;
                        final pctText = (ratio * 100).toStringAsFixed(1);
                        final txCount = countsByCategory[entry.key] ?? 0;
                        final catColor = AppColors.categoryColor(entry.key);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 26,
                                    height: 26,
                                    decoration: BoxDecoration(
                                      color: catColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.sm - 2,
                                      ),
                                    ),
                                    child: Icon(
                                      AppColors.categoryIcon(entry.key),
                                      size: 14,
                                      color: catColor,
                                    ),
                                  ),
                                  const AppGap.xs(),
                                  Expanded(
                                    child: Text(
                                      '${AppColors.categoryLabel(entry.key)} · $txCount GD',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(fontSize: 13),
                                    ),
                                  ),
                                  const AppGap.xs(),
                                  Flexible(
                                    child: Text(
                                      '${CurrencyFormatter.formatVnd(entry.value)} ($pctText%)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.end,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const AppGap.xxs(),
                              LinearProgressIndicator(
                                value: ratio.clamp(0.0, 1.0),
                                color: catColor,
                                backgroundColor: catColor.withValues(alpha: 0.14),
                                borderRadius: AppRadius.chip,
                                minHeight: 8,
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              const AppGap.md(),
              SectionHeader(
                title: 'Hạn mức tháng này',
                trailing: TextButton.icon(
                  onPressed: () => _openAddBudgetDialog(),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Đặt hạn mức'),
                ),
              ),
              const AppGap.xs(),
              ...state.budgetProgress.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: _BudgetProgressCard(
                    item: item,
                    onTap: () => _openAddBudgetDialog(existing: item.budget),
                  ),
                ),
              ),
            ],
            ),
          );

          return Column(
            children: [
              filterBar,
              Expanded(child: scrollableBody),
            ],
          );
        },
      ),
    );
  }
}

class _AnalyticsMiniStat extends StatelessWidget {
  const _AnalyticsMiniStat({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetProgressCard extends StatelessWidget {
  const _BudgetProgressCard({required this.item, this.onTap});

  final BudgetProgressItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pct = (item.ratio * 100).round();
    final remaining = item.remaining;
    final statusColor = switch (item.status) {
      BudgetStatus.safe => AppColors.incomeFor(context),
      BudgetStatus.warning => AppColors.warningFor(context),
      BudgetStatus.exceeded => AppColors.expenseFor(context),
    };
    final statusLabel = switch (item.status) {
      BudgetStatus.safe => '$pct% · An toàn',
      BudgetStatus.warning => '$pct% · Sắp chạm ngưỡng',
      BudgetStatus.exceeded => '$pct% · Vượt hạn mức',
    };

    final catColor = item.budget.category != null
        ? AppColors.categoryColor(item.budget.category!)
        : AppColors.seed;
    final catIcon = item.budget.category != null
        ? AppColors.categoryIcon(item.budget.category!)
        : Icons.account_balance_wallet_rounded;

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(catIcon, color: catColor, size: 18),
              ),
              const AppGap.xs(),
              Expanded(
                child: Text(
                  item.budget.category != null
                      ? 'Hạn mức ${AppColors.categoryLabel(item.budget.category!)}'
                      : item.budget.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const AppGap.xs(),
              Flexible(child: AppBadge(label: statusLabel, color: statusColor)),
            ],
          ),
          const AppGap.xs(),
          LinearProgressIndicator(
            value: item.ratio.clamp(0.0, 1.0),
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.15),
            borderRadius: AppRadius.chip,
            minHeight: 8,
          ),
          const AppGap.xs(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Đã chi: ${CurrencyFormatter.formatVnd(item.spentAmount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const AppGap.xs(),
              Flexible(
                child: Text(
                  remaining >= 0
                      ? 'Còn lại: ${CurrencyFormatter.formatVnd(remaining)}'
                      : 'Vượt: ${CurrencyFormatter.formatVnd(remaining.abs())}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: remaining >= 0
                        ? AppColors.incomeFor(context)
                        : AppColors.expenseFor(context),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Hạn mức: ${CurrencyFormatter.formatVnd(item.budget.limitAmount)} · Chạm để sửa',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
