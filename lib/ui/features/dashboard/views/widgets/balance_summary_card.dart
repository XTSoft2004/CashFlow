import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_progress_bar.dart';

/// Editorial Ledger Masthead: crisp tabular net balance directly on the ledger
/// canvas, proportional income/expense rule, monthly budget bar, and a calibrated
/// 7-day spending rhythm chart with a dashed daily-allowance reference line.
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
    final borderColor = AppColors.borderFor(context);
    final expenseColor = AppColors.expenseFor(context);
    final warningColor = AppColors.warningFor(context);

    final totalFlow = isAmountHidden ? 0 : totalIncome + totalExpense;
    final incomeShare = totalFlow > 0 ? totalIncome / totalFlow : 0.5;
    final hasBudget = monthlyBudget > 0;
    final actualRatio = hasBudget ? totalExpense / monthlyBudget : 0.0;
    final budgetRatio = actualRatio.clamp(0.0, 1.0);
    final budgetPct = (actualRatio * 100).round();
    final remaining = monthlyBudget - totalExpense;
    final budgetColor = actualRatio > 1.0
        ? expenseColor
        : (actualRatio >= 0.85 ? warningColor : scheme.primary);

    final statusLabel = isAmountHidden
        ? 'Đã ẩn số tiền'
        : !hasBudget
        ? 'Chưa đặt hạn mức'
        : actualRatio > 1
        ? 'Vượt hạn mức'
        : actualRatio == 1
        ? 'Chạm hạn mức'
        : actualRatio <= .6
        ? 'Tốt · $budgetPct%'
        : 'Đã dùng $budgetPct%';
    final statusIcon = isAmountHidden
        ? LucideIcons.eyeOff
        : actualRatio > 1
        ? LucideIcons.triangleAlert
        : LucideIcons.gauge;

    final chart = _MiniSevenDayChart(
      entries: entries,
      dailyAllowance: monthlyBudget ~/ 30,
      isAmountHidden: isAmountHidden,
    );

    final cardShadow = AppShadows.card(true);

    final budgetAndChartCard = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: borderColor.withValues(alpha: 0.75)),
        boxShadow: cardShadow,
      ),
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
            const SizedBox(height: 5),
            AppProgressBar(
              value: isAmountHidden ? 0 : budgetRatio,
              height: 4,
              color: budgetColor,
            ),
          ],
          const AppGap.sm(),
          chart,
        ],
      ),
    );

    final heroStatusColor = isAmountHidden || !hasBudget
        ? AppColors.heroMuted
        : actualRatio > 1
        ? AppColors.expenseDark
        : actualRatio >= .85
        ? AppColors.warningDark
        : AppColors.incomeDark;
    final heroDividerColor = AppColors.heroOnSurface.withValues(alpha: 0.14);

    final heroCard = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.heroSurface, AppColors.heroSurfaceEnd],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: [
          BoxShadow(
            color: AppColors.heroSurface.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: onToggleVisibility,
                    borderRadius: AppRadius.chip,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: AppColors.heroMuted.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Icon(
                            LucideIcons.wallet,
                            size: 12,
                            color: AppColors.heroMuted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Số dư ròng',
                          maxLines: 1,
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.heroMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (onToggleVisibility != null) ...[
                          const SizedBox(width: 6),
                          Semantics(
                            button: true,
                            label: isAmountHidden
                                ? 'Hiện số tiền'
                                : 'Ẩn số tiền',
                            child: Icon(
                              isAmountHidden
                                  ? LucideIcons.eyeOff
                                  : LucideIcons.eye,
                              size: 13,
                              color: AppColors.heroMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs + 3,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.heroOnSurface.withValues(alpha: 0.12),
                      borderRadius: AppRadius.chip,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 11, color: heroStatusColor),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel,
                          maxLines: 1,
                          style: textTheme.labelSmall?.copyWith(
                            color: heroStatusColor,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: isAmountHidden
                ? Text(
                    '•••• ₫',
                    maxLines: 1,
                    style: textTheme.headlineMedium?.copyWith(
                      color: AppColors.heroOnSurface,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  )
                : TweenAnimationBuilder<int>(
                    tween: IntTween(begin: 0, end: netBalance),
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Text(
                        CurrencyFormatter.formatVnd(value),
                        maxLines: 1,
                        style: textTheme.headlineMedium?.copyWith(
                          color: AppColors.heroOnSurface,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          Divider(height: 1, thickness: 1, color: heroDividerColor),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _FlowStatTile(
                    icon: LucideIcons.arrowDownLeft,
                    label: 'Thu tháng này',
                    amount: _maskOrFormat(totalIncome),
                    color: AppColors.incomeDark,
                    labelColor: AppColors.heroOnSurface.withValues(alpha: 0.72),
                  ),
                ),
                VerticalDivider(
                  width: AppSpacing.sm,
                  thickness: 1,
                  color: heroDividerColor,
                ),
                Expanded(
                  child: _FlowStatTile(
                    icon: LucideIcons.arrowUpRight,
                    label: 'Chi tháng này',
                    amount: _maskOrFormat(totalExpense),
                    color: AppColors.expenseDark,
                    labelColor: AppColors.heroOnSurface.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: AppRadius.chip,
            child: SizedBox(
              height: 3,
              child: totalFlow == 0
                  ? Container(color: heroDividerColor)
                  : Row(
                      children: [
                        Expanded(
                          flex: math.max(1, (incomeShare * 100).round()),
                          child: Container(color: AppColors.incomeDark),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          flex: math.max(1, ((1 - incomeShare) * 100).round()),
                          child: Container(color: AppColors.expenseDark),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [heroCard, const SizedBox(height: AppSpacing.sm), budgetAndChartCard],
    );
  }
}

class _FlowStatTile extends StatelessWidget {
  const _FlowStatTile({
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
    this.labelColor,
  });

  final IconData icon;
  final String label;
  final String amount;
  final Color color;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 12, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: labelColor ?? scheme.onSurfaceVariant,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  amount,
                  maxLines: 1,
                  style: textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
    const chartHeight = 36.0;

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
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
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
                                    child: SizedBox(width: 14, child: child),
                                  ),
                                );
                              },
                              child: Column(
                                children: [
                                  for (var i = 0; i < sortedCats.length; i++)
                                    Expanded(
                                      flex: math.max(1, sortedCats[i].value),
                                      child: Container(
                                        color: AppColors.categoryColor(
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
                          fontSize: 10,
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
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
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
          SizedBox(height: chartHeight + 36, child: chartStack),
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
                        color: AppColors.categoryColor(cat),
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
