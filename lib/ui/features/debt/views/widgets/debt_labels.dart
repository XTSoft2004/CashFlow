import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/domain/models/debt.dart';

String formatDay(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}'
    '/${d.year}';

extension DebtLabels on Debt {
  bool get isLent => direction == DebtDirection.lent;

  /// "Minh nợ bạn" or "Bạn nợ Minh".
  String get headline => isLent ? '$person nợ bạn' : 'Bạn nợ $person';

  String dueLabel(DateTime now) => switch (daysLeft(now)) {
    _ when isSettled => 'Đã xong',
    null => 'Không hẹn ngày',
    < 0 && final days => 'Quá hạn ${-days} ngày',
    0 => 'Hẹn hôm nay',
    1 => 'Hẹn ngày mai',
    final days => 'Còn $days ngày',
  };

  Color dueColor(BuildContext context, DateTime now) =>
      switch (daysLeft(now)) {
        _ when isSettled => AppColors.incomeFor(context),
        null => Theme.of(context).colorScheme.onSurfaceVariant,
        < 0 => AppColors.expenseFor(context),
        <= 3 => AppColors.warningFor(context),
        _ => Theme.of(context).colorScheme.onSurfaceVariant,
      };
}

/// Money coming back is green, money still owed is red.
Color debtColor(BuildContext context, DebtDirection direction) =>
    direction == DebtDirection.lent
    ? AppColors.incomeFor(context)
    : AppColors.expenseFor(context);

extension DebtMoveLabels on DebtMove {
  String get title => switch ((debt.isLent, payment != null)) {
    (true, false) => 'Cho ${debt.person} vay',
    (true, true) => '${debt.person} trả nợ bạn',
    (false, false) => 'Vay của ${debt.person}',
    (false, true) => 'Trả nợ ${debt.person}',
  };
}
