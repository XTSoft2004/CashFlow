import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_progress_bar.dart';
import 'package:cash_flow/ui/components/atoms/category_avatar.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';
import 'package:cash_flow/ui/features/analytics/views/widgets/category_donut_chart.dart';
import 'package:cash_flow/ui/features/analytics/views/widgets/monthly_report_dialog.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';
import 'package:cash_flow/ui/components/molecules/empty_state.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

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

  void _openMonthlyReport() {
    final state = widget.viewModel.state;
    if (state.isLoading || state.errorMessage != null) {
      final message = state.isLoading
          ? 'Đang tải dữ liệu thống kê.'
          : 'Chưa tải được dữ liệu thống kê để xuất báo cáo.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    showDialog<void>(
      context: context,
      builder: (_) => MonthlyReportDialog(
        analytics: state,
        categoryLabels: {
          if (widget.categoryTagRepository case final repository?)
            for (final category in repository.currentCategories)
              category.key: category.name,
        },
      ),
    );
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
      builder: (dialogContext) => AppDialog(
        title: existing != null
            ? 'Sửa hạn mức chi tiêu'
            : 'Đặt hạn mức chi tiêu',
        icon: LucideIcons.gauge,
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
              ),
            ),
          ],
        ),
        actions: [
          AppDialogAction(
            label: 'Hủy',
            onPressed: () => Navigator.of(dialogContext).pop(),
          ),
          AppDialogAction(
            label: 'Lưu',
            isPrimary: true,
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
              if (val != null && val > 0) {
                OcReaction.show(
                  context,
                  OcMotion.budgetSet,
                  message: 'Đã đặt hạn mức',
                );
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final borderColor = AppColors.borderFor(context);
    final softBg = AppColors.softSurfaceFor(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: CashFlowHeader(
        title: 'Thống kê',
        subtitle: 'Chi tiêu theo danh mục & hạn mức',
        actions: [
          CashFlowHeaderAction(
            icon: LucideIcons.fileText,
            tooltip: 'Báo cáo tháng PDF',
            onPressed: _openMonthlyReport,
          ),
          CashFlowHeaderAction(
            icon: LucideIcons.plus,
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

          final filterBar = Container(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: borderColor)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: DateFilterPreset.values.map((preset) {
                      final label = preset.label;
                      final selected = state.filter.datePreset == preset;
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: InkWell(
                          onTap: () => widget.viewModel.updateFilter(
                            state.filter.copyWith(datePreset: preset),
                          ),
                          borderRadius: AppRadius.chip,
                          child: AnimatedContainer(
                            duration: AppDurations.fast,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.gold
                                  : scheme.surface,
                              borderRadius: AppRadius.chip,
                              border: Border.all(
                                color: selected ? scheme.primary : borderColor,
                              ),
                            ),
                            child: Text(
                              label,
                              style: textTheme.labelMedium?.copyWith(
                                color: selected
                                    ? AppColors.ink
                                    : scheme.onSurfaceVariant,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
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
                                    : state.filter.copyWith(walletName: wallet),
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
                                      ? AppColors.goldSoft
                                      : (isLight
                                          ? AppColors.lightCard
                                          : softBg),
                                  borderRadius: AppRadius.chip,
                                  border: Border.all(
                                    color: selected
                                        ? scheme.primary
                                        : borderColor.withValues(alpha: 0.75),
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
                                        LucideIcons.wallet,
                                        size: 13,
                                        color: selected
                                            ? scheme.primary
                                            : scheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 5),
                                    ],
                                    Text(
                                      wallet ?? 'Tất cả ví',
                                      style: textTheme.labelSmall?.copyWith(
                                        color: selected
                                            ? scheme.primary
                                            : scheme.onSurface,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w500,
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
          );

          final scrollableBody = RefreshIndicator(
            onRefresh: widget.viewModel.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                88,
              ),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      IntrinsicHeight(
                        child: Row(
                          children: [
                            Expanded(
                              child: _LedgerMetricColumn(
                                label: 'Tổng thu',
                                value: CurrencyFormatter.formatVnd(
                                  state.totalIncome,
                                ),
                                color: AppColors.incomeFor(context),
                              ),
                            ),
                            VerticalDivider(
                              width: AppSpacing.lg,
                              color: borderColor.withValues(alpha: 0.75),
                            ),
                            Expanded(
                              child: _LedgerMetricColumn(
                                label: 'Tổng chi',
                                value: CurrencyFormatter.formatVnd(
                                  totalExpense,
                                ),
                                color: AppColors.expenseFor(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const AppGap.sm(),
                      Divider(
                        height: 1,
                        color: borderColor.withValues(alpha: 0.65),
                      ),
                      const AppGap.sm(),
                      IntrinsicHeight(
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
                            VerticalDivider(
                              width: 1,
                              color: borderColor.withValues(alpha: 0.75),
                            ),
                            Expanded(
                              child: _AnalyticsMiniStat(
                                label: 'Tiết kiệm',
                                value: state.totalIncome > 0
                                    ? '$savingsPct%'
                                    : '—',
                                valueColor: savingsPct >= 20
                                    ? AppColors.incomeFor(context)
                                    : scheme.onSurface,
                              ),
                            ),
                            VerticalDivider(
                              width: 1,
                              color: borderColor.withValues(alpha: 0.75),
                            ),
                            Expanded(
                              child: _AnalyticsMiniStat(
                                label: 'Giao dịch',
                                value: '${state.filteredCount} khoản',
                                valueColor: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const AppGap.lg(),
                const SectionHeader(title: 'Chi tiêu theo danh mục'),
                const AppGap.sm(),
                if (breakdown.isEmpty)
                  const AppCard(
                    child: EmptyState(
                      pose: OcPose.emptyAnalytics,
                      title: 'Chưa có dữ liệu chi tiêu',
                      subtitle: 'Ghi khoản chi đầu tiên để xem tiền đi đâu.',
                      mascotSize: 140,
                    ),
                  )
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
                          final catColor = context.categoryColor(entry.key);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CategoryAvatar(
                                      category: entry.key,
                                      size: 26,
                                    ),
                                    const AppGap.xs(),
                                    Expanded(
                                      child: Text(
                                        '${AppColors.categoryLabel(entry.key)} · $txCount khoản',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.titleSmall?.copyWith(
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    const AppGap.xs(),
                                    Flexible(
                                      child: Text(
                                        '${CurrencyFormatter.formatVnd(entry.value)} ($pctText%)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.end,
                                        style: textTheme.labelMedium?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                AppProgressBar(
                                  value: ratio,
                                  color: catColor,
                                  backgroundColor:
                                      catColor.withValues(alpha: 0.12),
                                  height: 5,
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                const AppGap.lg(),
                SectionHeader(
                  title: 'Hạn mức tháng này',
                  trailing: TextButton.icon(
                    onPressed: () => _openAddBudgetDialog(),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(LucideIcons.plus, size: 15),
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

class _LedgerMetricColumn extends StatelessWidget {
  const _LedgerMetricColumn({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.labelSmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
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
                    fontWeight: FontWeight.w600,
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
      BudgetStatus.warning => '$pct% · Gần chạm ngưỡng',
      BudgetStatus.exceeded => '$pct% · Vượt hạn mức',
    };

    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (item.budget.category != null)
                CategoryAvatar(
                  category: item.budget.category!,
                  size: 28,
                )
              else
                const Icon(LucideIcons.wallet, color: AppColors.seed, size: 17),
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
          AppProgressBar(
            value: item.ratio,
            color: statusColor,
            backgroundColor: statusColor.withValues(alpha: 0.14),
            height: 6,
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
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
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
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Hạn mức: ${CurrencyFormatter.formatVnd(item.budget.limitAmount)} · Bấm để chỉnh sửa',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}
