import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

/// Live snapshot prepared for Android Glance / iOS WidgetKit home screen widgets.
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.todayExpense,
    required this.todayCount,
    required this.monthExpense,
    required this.monthIncome,
    required this.monthlyBudgetRemaining,
  });

  final int todayExpense;
  final int todayCount;
  final int monthExpense;
  final int monthIncome;
  final int? monthlyBudgetRemaining;

  factory HomeWidgetSnapshot.fromData({
    required List<CashEntry> entries,
    required List<BudgetLimit> budgets,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    var todayExp = 0;
    var todayCnt = 0;
    var monthExp = 0;
    var monthInc = 0;

    for (final e in entries) {
      final d = e.occurredAt;
      final isSameDay =
          d.year == ref.year && d.month == ref.month && d.day == ref.day;
      final isSameMonth = d.year == ref.year && d.month == ref.month;

      if (isSameDay) {
        todayCnt++;
        if (e.type == CashEntryType.expense) {
          todayExp += e.amount;
        }
      }
      if (isSameMonth) {
        if (e.type == CashEntryType.expense) {
          monthExp += e.amount;
        } else {
          monthInc += e.amount;
        }
      }
    }

    BudgetLimit? monthlyBudget;
    for (final b in budgets) {
      if (b.category == null) {
        monthlyBudget = b;
        break;
      }
    }

    return HomeWidgetSnapshot(
      todayExpense: todayExp,
      todayCount: todayCnt,
      monthExpense: monthExp,
      monthIncome: monthInc,
      monthlyBudgetRemaining:
          monthlyBudget != null ? monthlyBudget.limitAmount - monthExp : null,
    );
  }
}
