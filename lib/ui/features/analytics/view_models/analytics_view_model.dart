import 'package:flutter/foundation.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';

@immutable
class BudgetProgressItem {
  const BudgetProgressItem({
    required this.budget,
    required this.spentAmount,
  });

  final BudgetLimit budget;
  final int spentAmount;

  double get ratio => budget.ratioFor(spentAmount);
  BudgetStatus get status => budget.statusFor(spentAmount);
  int get remaining => budget.limitAmount - spentAmount;
}

@immutable
class AnalyticsState {
  const AnalyticsState({
    this.entries = const [],
    this.budgets = const [],
    this.filter = const TransactionFilter(),
    this.isLoading = false,
    this.errorMessage,
  });

  final List<CashEntry> entries;
  final List<BudgetLimit> budgets;
  final TransactionFilter filter;
  final bool isLoading;
  final String? errorMessage;

  List<CashEntry> get filteredEntries =>
      entries.where((e) => filter.matches(e)).toList(growable: false);

  int get totalIncome => filteredEntries
      .where((e) => e.type == CashEntryType.income)
      .fold(0, (s, e) => s + e.amount);

  int get totalExpense => filteredEntries
      .where((e) => e.type == CashEntryType.expense)
      .fold(0, (s, e) => s + e.amount);

  int get netBalance => totalIncome - totalExpense;

  double get savingsRate => totalIncome > 0
      ? ((totalIncome - totalExpense) / totalIncome).clamp(-1.0, 1.0)
      : 0.0;

  int get filteredCount => filteredEntries.length;

  /// Expense totals grouped by category, sorted descending.
  Map<String, int> get expenseByCategory {
    final totals = <String, int>{};
    for (final e in filteredEntries) {
      if (e.type != CashEntryType.expense) continue;
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final item in sorted) item.key: item.value};
  }

  /// Expense transaction count grouped by category.
  Map<String, int> get expenseCountByCategory {
    final counts = <String, int>{};
    for (final e in filteredEntries) {
      if (e.type != CashEntryType.expense) continue;
      counts[e.category] = (counts[e.category] ?? 0) + 1;
    }
    return counts;
  }

  /// Evaluates each [BudgetLimit] against current-month recorded expenses.
  List<BudgetProgressItem> get budgetProgress {
    final now = DateTime.now();
    final monthExpenses = entries.where(
      (e) =>
          e.type == CashEntryType.expense &&
          e.occurredAt.year == now.year &&
          e.occurredAt.month == now.month,
    );
    return budgets.map((budget) {
      final spent = budget.category == null
          ? monthExpenses.fold(0, (s, e) => s + e.amount)
          : monthExpenses
              .where((e) => e.category == budget.category)
              .fold(0, (s, e) => s + e.amount);
      return BudgetProgressItem(budget: budget, spentAmount: spent);
    }).toList(growable: false);
  }

  List<BudgetProgressItem> get activeAlerts => budgetProgress
      .where((item) => item.status != BudgetStatus.safe)
      .toList(growable: false);

  AnalyticsState copyWith({
    List<CashEntry>? entries,
    List<BudgetLimit>? budgets,
    TransactionFilter? filter,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AnalyticsState(
      entries: entries ?? this.entries,
      budgets: budgets ?? this.budgets,
      filter: filter ?? this.filter,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AnalyticsViewModel extends ChangeNotifier {
  AnalyticsViewModel({
    required this._entryRepository,
    required this._budgetRepository,
  });

  final CashEntryRepository _entryRepository;
  final BudgetRepository _budgetRepository;

  AnalyticsState _state = const AnalyticsState();
  AnalyticsState get state => _state;

  Future<void> load() async {
    _emit(_state.copyWith(isLoading: true, clearError: true));
    final entriesRes = await _entryRepository.fetchEntries();
    final budgetsRes = await _budgetRepository.fetchBudgets();

    entriesRes.when(
      ok: (entries) {
        budgetsRes.when(
          ok: (budgets) => _emit(
            _state.copyWith(
              entries: entries,
              budgets: budgets,
              isLoading: false,
            ),
          ),
          err: (err) => _emit(
            _state.copyWith(isLoading: false, errorMessage: err.toString()),
          ),
        );
      },
      err: (err) => _emit(
        _state.copyWith(isLoading: false, errorMessage: err.toString()),
      ),
    );
  }

  void updateFilter(TransactionFilter filter) =>
      _emit(_state.copyWith(filter: filter));

  Future<void> saveBudget(BudgetLimit budget) async {
    final res = await _budgetRepository.saveBudget(budget);
    await res.when(
      ok: (_) => load(),
      err: (err) async => _emit(_state.copyWith(errorMessage: err.toString())),
    );
  }

  Future<void> deleteBudget(String id) async {
    final res = await _budgetRepository.deleteBudget(id);
    await res.when(
      ok: (_) => load(),
      err: (err) async => _emit(_state.copyWith(errorMessage: err.toString())),
    );
  }

  void _emit(AnalyticsState next) {
    _state = next;
    notifyListeners();
  }
}
