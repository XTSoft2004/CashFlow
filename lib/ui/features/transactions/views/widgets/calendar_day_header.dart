import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/day_label.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';

/// Title of the selected day's ledger, under the month grid.
class CalendarDayHeader extends StatelessWidget {
  const CalendarDayHeader({
    super.key,
    required this.day,
    required this.itemCount,
    required this.income,
    required this.expense,
  });

  final DateTime day;
  final int itemCount;
  final int income;
  final int expense;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    String two(int n) => n.toString().padLeft(2, '0');
    final date = '${two(day.day)}/${two(day.month)}/${day.year}';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dayLabel(day),
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                itemCount == 0 ? date : '$date · $itemCount khoản',
                style: textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const AppGap.sm(),
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (income > 0)
                  _Total(
                    '+${CurrencyFormatter.formatVnd(income)}',
                    AppColors.incomeFor(context),
                  ),
                if (expense > 0)
                  _Total(
                    '-${CurrencyFormatter.formatVnd(expense)}',
                    AppColors.expenseFor(context),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.labelLarge?.copyWith(
      color: color,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}
