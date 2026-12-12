import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';

class SqliteBudgetRepository implements BudgetRepository {
  SqliteBudgetRepository({required this._database});

  final AppDatabase _database;

  @override
  Future<Result<List<BudgetLimit>, Exception>> fetchBudgets() async {
    try {
      final db = await _database.database;
      final rows = await db.query('budgets');
      final budgets = rows
          .map(
            (r) => BudgetLimit(
              id: r['id']! as String,
              category: r['category'] as String?,
              limitAmount: r['limit_amount']! as int,
            ),
          )
          .toList(growable: false);
      return Ok(budgets);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> saveBudget(BudgetLimit budget) async {
    try {
      final db = await _database.database;
      await db.insert(
        'budgets',
        {
          'id': budget.id,
          'category': budget.category,
          'limit_amount': budget.limitAmount,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteBudget(String id) async {
    try {
      final db = await _database.database;
      await db.delete(
        'budgets',
        where: 'id = ?',
        whereArgs: [id],
      );
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }
}
