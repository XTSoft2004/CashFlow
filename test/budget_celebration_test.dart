import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/dashboard_mascot.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

CashEntry _expense(int amount, DateTime date, {bool isPending = false}) =>
    CashEntry(
      id: '$amount-$date',
      title: 'Chi',
      amount: amount,
      type: CashEntryType.expense,
      category: 'Food',
      occurredAt: date,
      isPending: isPending,
    );

void main() {
  final now = DateTime(2027, 1, 2);

  test('last month within the budget counts across the year boundary', () {
    final state = SettingsState(
      entries: [
        _expense(900, DateTime(2026, 12, 31)),
        _expense(5000, DateTime(2027, 1, 1)),
        _expense(5000, DateTime(2026, 12, 2), isPending: true),
      ],
    );
    expect(state.keptBudgetLastMonth(1000, now: now), isTrue);
    expect(state.keptBudgetLastMonth(800, now: now), isFalse);
    expect(state.keptBudgetLastMonth(0, now: now), isFalse);
  });

  test('a month without spending is not celebrated', () {
    expect(
      const SettingsState().keptBudgetLastMonth(1000, now: now),
      isFalse,
    );
  });

  test('mascot mood follows spending against the budget', () {
    expect(BudgetMood.of(spent: 10, budget: 0), BudgetMood.none);
    expect(BudgetMood.of(spent: 84, budget: 100), BudgetMood.safe);
    expect(BudgetMood.of(spent: 85, budget: 100), BudgetMood.warning);
    expect(BudgetMood.of(spent: 100, budget: 100), BudgetMood.warning);
    expect(BudgetMood.of(spent: 101, budget: 100), BudgetMood.exceeded);
  });
}
