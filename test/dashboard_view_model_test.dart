import 'package:cash_flow/data/repositories/in_memory_budget_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('monthly totals exclude earlier months and pending entries', () {
    CashEntry entry(
      String id,
      int amount,
      CashEntryType type,
      DateTime date, {
      bool pending = false,
    }) {
      return CashEntry(
        id: id,
        title: id,
        amount: amount,
        type: type,
        category: 'Other',
        occurredAt: date,
        isPending: pending,
      );
    }

    final december = DateTime(2026, 12, 1);
    final snapshot = DashboardState(
      referenceDate: december,
      entries: [
        entry('old', 500, CashEntryType.income, DateTime(2026, 11, 30)),
        entry('income', 300, CashEntryType.income, december),
        entry('expense', 120, CashEntryType.expense, december),
        entry('pending', 40, CashEntryType.expense, december, pending: true),
      ],
    );

    expect(snapshot.monthIncome, 300);
    expect(snapshot.monthExpense, 120);
    expect(snapshot.netBalance, 680);
  });

  test('dashboard loads the global budget and starts masked', () async {
    final budgets = InMemoryBudgetRepository(
      seed: const [BudgetLimit(id: 'food', category: 'Food', limitAmount: 500)],
    );
    final vm = DashboardViewModel(
      repository: InMemoryCashEntryRepository(
        storage: LocalCashStorageService(seed: const []),
      ),
      budgetRepository: budgets,
      hideUntilSettingsLoad: true,
    );
    addTearDown(vm.dispose);

    await vm.refreshBudget();
    expect(vm.state.monthlyBudget, 0);
    expect(vm.state.isAmountHidden, isTrue);
    await budgets.saveBudget(
      const BudgetLimit(id: 'monthly', limitAmount: 900),
    );
    await vm.refreshBudget();
    vm.applyLaunchPrivacy(false);
    expect(vm.state.monthlyBudget, 900);
    expect(vm.state.isAmountHidden, isFalse);
  });

  test('DashboardViewModel loads seed entries and computes totals', () async {
    final repo = InMemoryCashEntryRepository(
      storage: LocalCashStorageService(),
    );
    final vm = DashboardViewModel(repository: repo);
    addTearDown(vm.dispose);

    await vm.load();

    expect(vm.state.isLoading, isFalse);
    expect(vm.state.errorMessage, isNull);
    expect(vm.state.entries, hasLength(3));
    expect(vm.state.totalIncome, 25000000);
    expect(vm.state.totalExpense, 8750000);
    expect(vm.state.netBalance, 16250000);
  });

  test('DashboardViewModel adds and deletes entry', () async {
    final repo = InMemoryCashEntryRepository(
      storage: LocalCashStorageService(seed: const []),
    );
    final vm = DashboardViewModel(repository: repo);
    addTearDown(vm.dispose);

    await vm.addQuickSample();
    expect(vm.state.entries, hasLength(1));
    expect(vm.state.totalExpense, 55000);

    final id = vm.state.entries.first.id;
    await vm.deleteEntry(id);
    expect(vm.state.entries, isEmpty);
  });
}
