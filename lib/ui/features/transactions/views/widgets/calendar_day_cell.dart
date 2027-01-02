import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

/// Money moved by [entries], leaving out those still waiting for confirmation.
({int income, int expense}) dayTotals(List<CashEntry> entries) {
  var income = 0;
  var expense = 0;
  for (final e in entries) {
    if (e.isPending) continue;
    switch (e.type) {
      case CashEntryType.income:
        income += e.amount;
      case CashEntryType.expense:
        expense += e.amount;
      case CashEntryType.transfer:
        break;
    }
  }
  return (income: income, expense: expense);
}

/// One day of the month grid: its number, what was spent and earned, and a
/// background that deepens with spending. A day with nothing stays plain.
class CalendarDayCell extends StatelessWidget {
  const CalendarDayCell({
    super.key,
    required this.day,
    required this.entries,
    required this.transferCount,
    required this.debtCount,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final int day;
  final List<CashEntry> entries;
  final int transferCount;
  final int debtCount;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final itemCount = entries.length + transferCount + debtCount;
    final (:income, :expense) = dayTotals(entries);
    final photo = kIsWeb
        ? null
        : entries
              .expand((e) => e.photoPaths)
              .where((p) => !p.startsWith('receipt_') && File(p).existsSync())
              .firstOrNull;
    final background = switch ((expense, income)) {
      (>= 500000, _) => AppColors.heatHigh,
      (>= 100000, _) => AppColors.heatMedium,
      (> 0, _) => AppColors.heatLow,
      (_, > 0) => AppColors.heatIncome,
      _ when itemCount > 0 => AppColors.softSurfaceFor(context),
      _ => Colors.transparent,
    };
    final radius = BorderRadius.circular(AppRadius.md);
    final amounts = [
      if (expense > 0)
        _CellAmount('-${compactVnd(expense)}', AppColors.expenseFor(context)),
      if (income > 0)
        _CellAmount('+${compactVnd(income)}', AppColors.incomeFor(context)),
    ];

    return Semantics(
      button: true,
      selected: isSelected,
      label: 'Ngày $day, $itemCount giao dịch',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: background,
        borderRadius: radius,
        clipBehavior: photo == null ? Clip.none : Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (photo == null)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxs),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _DayNumber(
                          day: day,
                          isToday: isToday,
                          isActive: itemCount > 0,
                        ),
                        ...amounts,
                      ],
                    ),
                  ),
                )
              else
                // The photo stays clear; the amounts keep the spending colour
                // behind them.
                Column(
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            File(photo),
                            fit: BoxFit.cover,
                            cacheWidth: 160,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(AppSpacing.xxs),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topLeft,
                              child: _DayNumber(
                                day: day,
                                isToday: isToday,
                                isActive: true,
                                background: AppColors.lightCard,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xxs,
                        vertical: 2,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(children: amounts),
                      ),
                    ),
                  ],
                ),
              if (transferCount > 0)
                Positioned(
                  top: AppSpacing.xxs,
                  right: AppSpacing.xxs,
                  child: _CellMark(
                    LucideIcons.arrowLeftRight,
                    onPhoto: photo != null,
                  ),
                ),
              // Opposite the transfer mark, unless a photo puts the day
              // number in that corner.
              if (debtCount > 0)
                Positioned(
                  top: photo != null && transferCount > 0
                      ? AppSpacing.xxs + _CellMark.size
                      : AppSpacing.xxs,
                  left: photo == null ? AppSpacing.xxs : null,
                  right: photo == null ? null : AppSpacing.xxs,
                  child: _CellMark(
                    LucideIcons.handCoins,
                    onPhoto: photo != null,
                  ),
                ),
              if (isSelected)
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: AppColors.ink,
                      width: AppStroke.bold,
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

/// Small corner icon for money that moved without being spent or earned.
class _CellMark extends StatelessWidget {
  const _CellMark(this.icon, {required this.onPhoto});

  static const double size = 14;

  final IconData icon;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: onPhoto ? AppColors.lightCard : null,
      borderRadius: AppRadius.chip,
    ),
    child: Icon(icon, size: 10, color: AppColors.ink),
  );
}

class _DayNumber extends StatelessWidget {
  const _DayNumber({
    required this.day,
    required this.isToday,
    required this.isActive,
    this.background,
  });

  final int day;
  final bool isToday;
  final bool isActive;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isToday ? scheme.primary : background,
        borderRadius: AppRadius.chip,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: background == null ? AppSpacing.xs : 6,
        ),
        child: Text(
          '$day',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontSize: background == null ? null : 12,
            fontWeight: isActive || isToday ? FontWeight.w700 : FontWeight.w500,
            color: isToday
                ? scheme.onPrimary
                : isActive
                ? scheme.onSurface
                : scheme.onSurfaceVariant,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}

/// "54k", "4,6tr": short enough for a calendar cell.
String compactVnd(int amount) {
  if (amount >= 999500) {
    final millions = (amount / 1000000).toStringAsFixed(1);
    return '${millions.replaceFirst('.0', '').replaceFirst('.', ',')}tr';
  }
  if (amount >= 1000) return '${(amount / 1000).round()}k';
  return '$amountđ';
}

class _CellAmount extends StatelessWidget {
  const _CellAmount(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    style: Theme.of(context).textTheme.labelSmall?.copyWith(
      color: color,
      fontSize: 10,
      height: 1.25,
      letterSpacing: 0,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

/// Explains the background colours of [CalendarDayCell].
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key});

  @override
  Widget build(BuildContext context) => const Wrap(
    alignment: WrapAlignment.center,
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.xxs,
    children: [
      _LegendItem(AppColors.heatLow, 'Dưới 100k'),
      _LegendItem(AppColors.heatMedium, '100k–500k'),
      _LegendItem(AppColors.heatHigh, 'Từ 500k'),
      _LegendItem(AppColors.heatIncome, 'Chỉ có thu'),
    ],
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(AppSpacing.xxs),
          border: Border.all(color: AppColors.borderFor(context)),
        ),
      ),
      const SizedBox(width: AppSpacing.xxs),
      Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}
