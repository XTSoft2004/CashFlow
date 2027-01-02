import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_progress_bar.dart';
import 'package:cash_flow/ui/components/atoms/spiral_backdrop.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/dashboard_mascot.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

/// Dashboard opening: the indigo balance hero with Ốc, then a paper card with
/// the monthly budget bar and the 7-day spending chart.
class BalanceSummaryCard extends StatelessWidget {
  const BalanceSummaryCard({
    super.key,
    required this.netBalance,
    required this.totalIncome,
    required this.totalExpense,
    this.entries = const [],
    this.monthlyBudget = 0,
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
    final scheme = Theme.of(context).colorScheme;
    final expenseColor = AppColors.expenseFor(context);
    final warningColor = AppColors.warningFor(context);

    final hasBudget = monthlyBudget > 0;
    final actualRatio = hasBudget ? totalExpense / monthlyBudget : 0.0;
    final budgetRatio = actualRatio.clamp(0.0, 1.0);
    final budgetPct = (actualRatio * 100).round();
    final remaining = monthlyBudget - totalExpense;
    final budgetColor = actualRatio > 1.0
        ? expenseColor
        : (actualRatio >= BudgetMood.warningRatio
              ? warningColor
              : AppColors.incomeFor(context));

    final chart = _MiniSevenDayChart(
      entries: entries,
      dailyAllowance: monthlyBudget ~/ 30,
      isAmountHidden: isAmountHidden,
    );

    final budgetAndChartCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasBudget) ...[
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: [
                Text(
                  'Hạn mức ${_maskOrFormat(monthlyBudget)}',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  isAmountHidden
                      ? '••••'
                      : remaining >= 0
                      ? 'Còn ${_maskOrFormat(remaining)} ($budgetPct%)'
                      : 'Vượt ${_maskOrFormat(remaining.abs())}',
                  style: textTheme.labelSmall?.copyWith(
                    color: budgetColor,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const AppGap.xs(),
            AppProgressBar(
              value: isAmountHidden ? 0 : budgetRatio,
              height: 10,
              color: budgetColor,
            ),
          ],
          if (hasBudget) const AppGap.md(),
          chart,
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BalanceHero(
          netBalance: netBalance,
          incomeText: _maskOrFormat(totalIncome),
          expenseText: _maskOrFormat(totalExpense),
          isAmountHidden: isAmountHidden,
          onToggleVisibility: onToggleVisibility,
          mood: BudgetMood.of(spent: totalExpense, budget: monthlyBudget),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            0,
          ),
          child: budgetAndChartCard,
        ),
      ],
    );
  }
}

/// Full-bleed indigo masthead: balance, month flow, and Ốc standing on the
/// gold rule.
class _BalanceHero extends StatelessWidget {
  const _BalanceHero({
    required this.netBalance,
    required this.incomeText,
    required this.expenseText,
    required this.isAmountHidden,
    required this.onToggleVisibility,
    required this.mood,
  });

  final int netBalance;
  final String incomeText;
  final String expenseText;
  final bool isAmountHidden;
  final VoidCallback? onToggleVisibility;
  final BudgetMood mood;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final balanceStyle = textTheme.displaySmall?.copyWith(
      color: AppColors.heroOnSurface,
      fontWeight: FontWeight.w700,
      letterSpacing: -1,
      height: 1.15,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return SpiralBackdrop(
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(
            bottom: BorderSide(color: AppColors.gold, width: AppStroke.rule),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.xs,
            AppSpacing.xs,
            AppStroke.rule,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final mascot = (constraints.maxWidth * 0.36).clamp(88.0, 148.0);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: _BalanceLabel(
                              isAmountHidden: isAmountHidden,
                              onToggleVisibility: onToggleVisibility,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: isAmountHidden
                                ? Text(
                                    '•••• ₫',
                                    maxLines: 1,
                                    style: balanceStyle,
                                  )
                                : TweenAnimationBuilder<int>(
                                    tween: IntTween(begin: 0, end: netBalance),
                                    duration: const Duration(milliseconds: 420),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, value, _) => Text(
                                      CurrencyFormatter.formatVnd(value),
                                      maxLines: 1,
                                      style: balanceStyle,
                                    ),
                                  ),
                          ),
                          const AppGap.xs(),
                          _FlowStatLine(
                            icon: LucideIcons.arrowDownLeft,
                            label: 'Thu tháng này',
                            amount: incomeText,
                            color: AppColors.incomeDark,
                          ),
                          const AppGap.xs(),
                          _FlowStatLine(
                            icon: LucideIcons.arrowUpRight,
                            label: 'Chi tháng này',
                            amount: expenseText,
                            color: AppColors.expenseDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const AppGap.xs(),
                  // The artwork keeps a margin around the feet; drop it
                  // so Ốc stands on the rule.
                  Transform.translate(
                    offset: Offset(0, mascot * 0.07),
                    child: DashboardMascot(
                      mood: mood,
                      amountsHidden: isAmountHidden,
                      size: mascot,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BalanceLabel extends StatelessWidget {
  const _BalanceLabel({
    required this.isAmountHidden,
    required this.onToggleVisibility,
  });

  final bool isAmountHidden;
  final VoidCallback? onToggleVisibility;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggleVisibility,
      borderRadius: AppRadius.chip,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Số dư ròng',
              maxLines: 1,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.heroMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (onToggleVisibility != null) ...[
              const AppGap.xs(),
              Semantics(
                button: true,
                label: isAmountHidden ? 'Hiện số tiền' : 'Ẩn số tiền',
                child: Icon(
                  isAmountHidden ? LucideIcons.eyeOff : LucideIcons.eye,
                  size: 18,
                  color: AppColors.heroMuted,
                ),
              ),
              const AppGap.xxs(),
            ],
          ],
        ),
      ),
    );
  }
}

class _FlowStatLine extends StatelessWidget {
  const _FlowStatLine({
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 15, color: AppColors.ink),
          ),
          const AppGap.xs(),
          Text(
            label,
            maxLines: 1,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.heroOnSurface,
            ),
          ),
          const AppGap.xs(),
          Text(
            amount,
            maxLines: 1,
            style: textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniSevenDayChart extends StatelessWidget {
  const _MiniSevenDayChart({
    required this.entries,
    required this.dailyAllowance,
    required this.isAmountHidden,
  });

  final List<CashEntry> entries;
  final int dailyAllowance;
  final bool isAmountHidden;

  String _formatCompact(int amount) {
    if (isAmountHidden) return '••';
    if (amount >= 1000000) {
      final m = amount / 1000000;
      return '${m.toStringAsFixed(m >= 10 ? 0 : 1)}tr';
    }
    return '${(amount / 1000).round()}k';
  }

  String _dayLabel(DateTime date, bool isToday) {
    if (isToday) return 'Nay';
    return '${date.day}/${date.month}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final borderColor = AppColors.borderFor(context);
    final expenseColor = AppColors.expenseFor(context);
    final now = DateTime.now();

    final days = List<DateTime>.generate(
      7,
      (idx) => now.subtract(Duration(days: 6 - idx)),
    );
    final dayCategoryTotals = List.generate(7, (_) => <String, int>{});
    final indexByDay = {
      for (final (index, day) in days.indexed)
        (day.year, day.month, day.day): index,
    };
    for (final entry in entries) {
      if (entry.isPending || entry.type != CashEntryType.expense) continue;
      final date = entry.occurredAt.toLocal();
      final index = indexByDay[(date.year, date.month, date.day)];
      if (index == null) continue;
      final byCategory = dayCategoryTotals[index];
      byCategory.update(
        entry.category,
        (sum) => sum + entry.amount,
        ifAbsent: () => entry.amount,
      );
    }

    final dayTotals = dayCategoryTotals
        .map((m) => m.values.fold(0, (s, v) => s + v))
        .toList();

    final activeCategories = <String>{
      for (final m in dayCategoryTotals) ...m.keys,
    }.toList();

    final peak = dayTotals.fold(0, math.max);
    final showAllowance = peak > 0 && dailyAllowance > 0 && !isAmountHidden;
    final maxVal = math.max(showAllowance ? dailyAllowance * 2 : 0, peak);
    final allowanceFraction = maxVal > 0
        ? (dailyAllowance / maxVal).clamp(0.1, 0.85)
        : 0.4;
    const chartHeight = 64.0;

    final chartStack = Stack(
      children: [
        if (showAllowance)
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 20),
              child: Align(
                alignment: Alignment(0, 1 - 2 * allowanceFraction),
                child: CustomPaint(
                  size: const Size(double.infinity, 1),
                  painter: _DashedRulePainter(
                    color: scheme.primary.withValues(alpha: 0.45),
                  ),
                ),
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(7, (index) {
            final val = dayTotals[index];
            final catMap = dayCategoryTotals[index];
            final isToday = index == 6;
            final barFraction = val == 0 || maxVal == 0
                ? 0.0
                : (val / maxVal).clamp(0.08, 1.0);
            final labelColor = showAllowance && val > dailyAllowance
                ? expenseColor
                : (isToday ? scheme.primary : scheme.onSurfaceVariant);

            final sortedCats = catMap.entries.toList()
              ..sort((a, b) => b.value.compareTo(a.value));

            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    height: 14,
                    child: val > 0
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _formatCompact(val),
                              style: textTheme.labelSmall?.copyWith(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: labelColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 2),
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: barFraction > 0
                          ? TweenAnimationBuilder<double>(
                              tween: Tween<double>(begin: 0, end: barFraction),
                              duration: Duration(
                                milliseconds: 300 + index * 45,
                              ),
                              curve: Curves.easeOutCubic,
                              builder: (context, animFraction, child) {
                                return FractionallySizedBox(
                                  heightFactor: animFraction.clamp(0.02, 1.0),
                                  alignment: Alignment.bottomCenter,
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(6),
                                    ),
                                    child: SizedBox(width: 20, child: child),
                                  ),
                                );
                              },
                              child: Column(
                                children: [
                                  for (var i = 0; i < sortedCats.length; i++)
                                    Expanded(
                                      flex: math.max(1, sortedCats[i].value),
                                      child: Container(
                                        color: context.categoryColor(
                                          sortedCats[i].key,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            )
                          : Container(
                              width: 12,
                              height: 2,
                              decoration: BoxDecoration(
                                color: borderColor,
                                borderRadius: AppRadius.chip,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    height: 16,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _dayLabel(days[index], isToday),
                        style: textTheme.labelSmall?.copyWith(
                          color: isToday
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          fontWeight: isToday
                              ? FontWeight.w600
                              : FontWeight.w400,
                          fontSize: 11,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );

    return Semantics(
      label: showAllowance
          ? 'Nhịp chi tiêu 7 ngày gần đây theo danh mục, định mức mỗi ngày khoảng ${(dailyAllowance / 1000).round()} nghìn đồng'
          : 'Nhịp chi tiêu 7 ngày gần đây theo danh mục',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xxs,
            children: [
              Text(
                'Chi tiêu 7 ngày qua',
                style: textTheme.titleMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (showAllowance)
                Text(
                  'Mức cho phép ~${(dailyAllowance / 1000).round()}k/ngày',
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(height: chartHeight + 38, child: chartStack),
          if (activeCategories.isNotEmpty) ...[
            const AppGap.xs(),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xxs,
              children: activeCategories.map((cat) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: context.categoryColor(cat),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      AppColors.categoryLabel(cat),
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _DashedRulePainter extends CustomPainter {
  const _DashedRulePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dashWidth = 4.0;
    const dashSpace = 4.0;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(math.min(x + dashWidth, size.width), 0),
        paint,
      );
      x += dashWidth + dashSpace;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRulePainter oldDelegate) =>
      oldDelegate.color != color;
}
