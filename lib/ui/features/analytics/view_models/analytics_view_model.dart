import 'package:flutter/foundation.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';

@immutable
class BudgetProgressItem {
  const BudgetProgressItem({required this.budget, required this.spentAmount});

  final BudgetLimit budget;
  final int spentAmount;

  double get ratio => budget.ratioFor(spentAmount);
  BudgetStatus get status => budget.statusFor(spentAmount);
  int get remaining => budget.limitAmount - spentAmount;
}

@immutable
class AnalyticsState {
  AnalyticsState({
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

  late final _totals = _calculateTotals();
  late final List<CashEntry> filteredEntries = _totals.entries;
  int get totalIncome => _totals.income;
  int get totalExpense => _totals.expense;
  int get netBalance => totalIncome - totalExpense;
  double get savingsRate =>
      totalIncome > 0 ? (netBalance / totalIncome).clamp(-1.0, 1.0) : 0.0;
  int get filteredCount => filteredEntries.length;
  Map<String, int> get expenseByCategory => _totals.amounts;
  Map<String, int> get expenseCountByCategory => _totals.counts;

  List<DateTime> reportMonths(DateTime now) {
    final months = {
      DateTime(now.year, now.month),
      DateTime(now.year, now.month - 1),
    };
    for (final entry in entries) {
      if (entry.isPending || entry.type == CashEntryType.transfer) continue;
      final date = entry.occurredAt.toLocal();
      months.add(DateTime(date.year, date.month));
    }
    return months.toList()..sort((a, b) => b.compareTo(a));
  }

  /// A report uses an entire calendar month and its own wallet selection.
  AnalyticsState forReportMonth(DateTime month, {String? walletName}) {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    return AnalyticsState(
      entries: entries
          .where(
            (entry) =>
                entry.type != CashEntryType.transfer &&
                !entry.occurredAt.isBefore(start) &&
                entry.occurredAt.isBefore(end),
          )
          .toList(growable: false),
      budgets: budgets,
      filter: TransactionFilter(walletName: walletName),
    );
  }

  ({
    List<CashEntry> entries,
    int income,
    int expense,
    Map<String, int> amounts,
    Map<String, int> counts,
  })
  _calculateTotals() {
    final filtered = <CashEntry>[];
    final amounts = <String, int>{};
    final counts = <String, int>{};
    var income = 0;
    var expense = 0;
    for (final entry in entries) {
      if (entry.isPending || !filter.matches(entry)) continue;
      filtered.add(entry);
      if (entry.type == CashEntryType.income) {
        income += entry.amount;
      } else if (entry.type == CashEntryType.expense) {
        expense += entry.amount;
        amounts.update(
          entry.category,
          (sum) => sum + entry.amount,
          ifAbsent: () => entry.amount,
        );
        counts.update(entry.category, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final ordered = amounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return (
      entries: List.unmodifiable(filtered),
      income: income,
      expense: expense,
      amounts: Map.unmodifiable(Map.fromEntries(ordered)),
      counts: Map.unmodifiable(counts),
    );
  }

  final _budgetProgressByMonth = <(int, int), List<BudgetProgressItem>>{};

  List<BudgetProgressItem> get budgetProgress {
    final now = DateTime.now();
    return budgetProgressFor(now);
  }

  List<BudgetProgressItem> budgetProgressFor(DateTime month) {
    return _budgetProgressByMonth.putIfAbsent((
      month.year,
      month.month,
    ), () => _calculateBudgetProgress(month));
  }

  List<BudgetProgressItem> _calculateBudgetProgress(DateTime now) {
    final byCategory = <String, int>{};
    var monthlyTotal = 0;
    for (final entry in entries) {
      final date = entry.occurredAt.toLocal();
      if (entry.isPending ||
          entry.type != CashEntryType.expense ||
          date.year != now.year ||
          date.month != now.month) {
        continue;
      }
      monthlyTotal += entry.amount;
      byCategory.update(
        entry.category,
        (sum) => sum + entry.amount,
        ifAbsent: () => entry.amount,
      );
    }
    return List.unmodifiable(
      budgets.map(
        (budget) => BudgetProgressItem(
          budget: budget,
          spentAmount: budget.category == null
              ? monthlyTotal
              : byCategory[budget.category] ?? 0,
        ),
      ),
    );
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

  AnalyticsState _state = AnalyticsState();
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

  Future<void> refreshEntries() async {
    final result = await _entryRepository.fetchEntries();
    result.when(
      ok: (entries) {
        if (!identical(entries, _state.entries)) {
          _emit(_state.copyWith(entries: entries));
        }
      },
      err: (_) {},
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

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _emit(AnalyticsState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }
}
