import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/metric_tile.dart';

/// Emerald-obsidian hero summary with gradient card, 7-day bar chart,
/// privacy eye toggle, quick actions, and twin income/expense tiles.
class BalanceSummaryCard extends StatelessWidget {
  const BalanceSummaryCard({
    super.key,
    required this.netBalance,
    required this.totalIncome,
    required this.totalExpense,
    this.entries = const [],
    this.monthlyBudget = 10000000,
    this.isAmountHidden = false,
    this.onToggleVisibility,
    this.onQuickAdd,
    this.onQuickQr,
  });

  final int netBalance;
  final int totalIncome;
  final int totalExpense;
  final List<CashEntry> entries;
  final int monthlyBudget;
  final bool isAmountHidden;
  final VoidCallback? onToggleVisibility;
  final VoidCallback? onQuickAdd;
  final VoidCallback? onQuickQr;

  String _maskOrFormat(int amount) =>
      isAmountHidden ? '•••• ₫' : CurrencyFormatter.formatVnd(amount);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final budgetRatio =
        monthlyBudget > 0 ? (totalExpense / monthlyBudget).clamp(0.0, 1.0) : 0.0;
    final remaining = monthlyBudget - totalExpense;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.sm + 2),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.heroSurface, AppColors.heroSurfaceEnd],
            ),
            borderRadius: BorderRadius.circular(AppRadius.hero),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Số dư ròng',
                      style: textTheme.labelLarge?.copyWith(
                        color: AppColors.heroMuted,
                      ),
                    ),
                  ),
                  if (onToggleVisibility != null)
                    IconButton(
                      tooltip: isAmountHidden
                          ? 'Hiện số tiền'
                          : 'Ẩn số tiền',
                      onPressed: onToggleVisibility,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        isAmountHidden
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: AppColors.heroMuted,
                        size: 20,
                      ),
                    ),
                ],
              ),
              Text(
                _maskOrFormat(netBalance),
                style: textTheme.headlineMedium?.copyWith(
                  color: AppColors.heroOnSurface,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const AppGap.sm(),
              ClipRRect(
                borderRadius: AppRadius.chip,
                child: LinearProgressIndicator(
                  value: budgetRatio,
                  minHeight: 6,
                  backgroundColor: AppColors.heroBarNormal,
                  color: budgetRatio >= 0.85
                      ? AppColors.heroBarAlert
                      : AppColors.heroBarToday,
                ),
              ),
              const AppGap.xs(),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                children: [
                  Text(
                    'Hạn mức ${CurrencyFormatter.formatVnd(monthlyBudget)}',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.heroMuted,
                    ),
                  ),
                  Text(
                    remaining >= 0
                        ? 'Còn ${_maskOrFormat(remaining)}'
                        : 'Vượt ${_maskOrFormat(remaining.abs())}',
                    style: textTheme.labelSmall?.copyWith(
                      color: remaining >= 0
                          ? AppColors.heroOnSurface
                          : AppColors.heroBarAlert,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const AppGap.xs(),
              _MiniSevenDayChart(
                entries: entries,
                dailyAllowance: monthlyBudget ~/ 30,
              ),
              if (onQuickAdd != null || onQuickQr != null) ...[
                const AppGap.sm(),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (onQuickAdd != null)
                      _HeroActionPill(
                        icon: Icons.add_rounded,
                        label: 'Ghi thu/chi',
                        onTap: onQuickAdd!,
                        highlighted: true,
                      ),
                    if (onQuickQr != null)
                      _HeroActionPill(
                        icon: Icons.qr_code_scanner_rounded,
                        label: 'Quét VietQR',
                        onTap: onQuickQr!,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const AppGap.xs(),
        Row(
          children: [
            Expanded(
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: MetricTile(
                  label: 'Thu tháng này',
                  value: _maskOrFormat(totalIncome),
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
                  label: 'Chi tháng này',
                  value: _maskOrFormat(totalExpense),
                  valueColor: AppColors.expenseFor(context),
                  icon: Icons.north_east_rounded,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroActionPill extends StatelessWidget {
  const _HeroActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final bg = highlighted
        ? AppColors.heroBarToday
        : Colors.white.withValues(alpha: 0.10);
    final fg = highlighted ? AppColors.heroSurface : AppColors.heroOnSurface;

    return Material(
      color: bg,
      borderRadius: AppRadius.chip,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.chip,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const AppGap.xxs(),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniSevenDayChart extends StatelessWidget {
  const _MiniSevenDayChart({
    required this.entries,
    required this.dailyAllowance,
  });

  final List<CashEntry> entries;
  final int dailyAllowance;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayTotals = List<int>.generate(7, (idx) {
      final date = now.subtract(Duration(days: 6 - idx));
      return entries
          .where(
            (e) =>
                e.type == CashEntryType.expense &&
                e.occurredAt.year == date.year &&
                e.occurredAt.month == date.month &&
                e.occurredAt.day == date.day,
          )
          .fold(0, (s, e) => s + e.amount);
    });

    final maxVal = math.max(dailyAllowance, dayTotals.fold(0, math.max));

    return Semantics(
      label:
          'Biểu đồ chi tiêu 7 ngày gần đây, hạn mức mỗi ngày khoảng ${(dailyAllowance / 1000).round()} nghìn đồng',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.xs,
            children: [
              Text(
                '7 ngày gần đây',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.heroMuted,
                ),
              ),
              Text(
                'Nên chi ~${(dailyAllowance / 1000).round()}k/ngày',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.heroBarToday,
                ),
              ),
            ],
          ),
          const AppGap.xs(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(7, (index) {
              final val = dayTotals[index];
              final isToday = index == 6;
              final heightFactor = maxVal > 0
                  ? (val / maxVal).clamp(0.15, 1.0)
                  : 0.15;
              final barColor = val > dailyAllowance
                  ? AppColors.heroBarAlert
                  : (isToday ? AppColors.heroBarToday : AppColors.heroBarNormal);

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 28,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: FractionallySizedBox(
                            heightFactor: heightFactor,
                            child: Container(
                              decoration: BoxDecoration(
                                color: barColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const AppGap.xxs(),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          isToday ? 'Nay' : 'N-${6 - index}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: isToday
                                ? AppColors.heroBarToday
                                : AppColors.heroMuted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
