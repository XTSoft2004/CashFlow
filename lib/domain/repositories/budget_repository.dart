import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';

abstract interface class BudgetRepository {
  Future<Result<List<BudgetLimit>, Exception>> fetchBudgets();
  Future<Result<void, Exception>> saveBudget(BudgetLimit budget);
  Future<Result<void, Exception>> deleteBudget(String id);
}
