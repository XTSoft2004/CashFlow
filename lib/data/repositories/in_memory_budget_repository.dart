import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';

class InMemoryBudgetRepository implements BudgetRepository {
  InMemoryBudgetRepository({List<BudgetLimit>? seed})
    : _budgets = List<BudgetLimit>.from(seed ?? _defaultSeed);

  final List<BudgetLimit> _budgets;

  static const List<BudgetLimit> _defaultSeed = [
    BudgetLimit(id: 'budget-monthly', limitAmount: 10000000),
    BudgetLimit(id: 'budget-food', category: 'Food', limitAmount: 2000000),
    BudgetLimit(
      id: 'budget-housing',
      category: 'Housing',
      limitAmount: 7500000,
    ),
  ];

  @override
  Future<Result<List<BudgetLimit>, Exception>> fetchBudgets() async {
    return Ok(List.unmodifiable(_budgets));
  }

  @override
  Future<Result<void, Exception>> saveBudget(BudgetLimit budget) async {
    final index = _budgets.indexWhere((b) => b.id == budget.id);
    if (index >= 0) {
      _budgets[index] = budget;
    } else {
      _budgets.add(budget);
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> deleteBudget(String id) async {
    _budgets.removeWhere((b) => b.id == id);
    return const Ok(null);
  }
}
