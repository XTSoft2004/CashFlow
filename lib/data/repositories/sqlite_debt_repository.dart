import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/repositories/debt_repository.dart';

class SqliteDebtRepository extends ChangeNotifier implements DebtRepository {
  SqliteDebtRepository({required this._database});

  final AppDatabase _database;

  static const _debts = 'debts';
  static const _payments = 'debt_payments';

  @override
  Future<Result<List<Debt>, Exception>> fetchDebts() async {
    try {
      final db = await _database.database;
      final paymentRows = await db.query(_payments, orderBy: 'paid_at DESC');
      final payments = <String, List<DebtPayment>>{};
      for (final r in paymentRows) {
        payments
            .putIfAbsent(r['debt_id']! as String, () => [])
            .add(
              DebtPayment(
                id: r['id']! as String,
                amount: r['amount']! as int,
                paidAt: DateTime.parse(r['paid_at']! as String).toLocal(),
                walletName: r['wallet_name'] as String?,
              ),
            );
      }
      final rows = await db.query(_debts, orderBy: 'started_at DESC');
      return Ok([
        for (final r in rows)
          Debt(
            id: r['id']! as String,
            person: r['person']! as String,
            direction: DebtDirection.values.byName(r['direction']! as String),
            amount: r['amount']! as int,
            startedAt: DateTime.parse(r['started_at']! as String).toLocal(),
            dueDate: switch (r['due_date']) {
              final String day => DateTime.parse(day),
              _ => null,
            },
            walletName: r['wallet_name'] as String?,
            note: r['note'] as String?,
            payments: payments[r['id']] ?? const [],
          ),
      ]);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  Future<Result<void, Exception>> _write(
    Future<void> Function(DatabaseExecutor db) change,
  ) async {
    try {
      final db = await _database.database;
      await db.transaction(change);
    } on Exception catch (e) {
      return Err(e);
    }
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> saveDebt(Debt debt) => _write(
    (db) => db.insert(_debts, {
      'id': debt.id,
      'person': debt.person,
      'direction': debt.direction.name,
      'amount': debt.amount,
      // UTC, so text order is time order.
      'started_at': debt.startedAt.toUtc().toIso8601String(),
      // A plain day: it must not shift with the time zone.
      'due_date': debt.dueDate?.toIso8601String().substring(0, 10),
      'wallet_name': debt.walletName,
      'note': debt.note,
    }, conflictAlgorithm: ConflictAlgorithm.replace),
  );

  @override
  Future<Result<void, Exception>> deleteDebt(String id) => _write((db) async {
    await db.delete(_payments, where: 'debt_id = ?', whereArgs: [id]);
    await db.delete(_debts, where: 'id = ?', whereArgs: [id]);
  });

  @override
  Future<Result<void, Exception>> addPayment(
    String debtId,
    DebtPayment payment,
  ) => _write(
    (db) => db.insert(_payments, {
      'id': payment.id,
      'debt_id': debtId,
      'amount': payment.amount,
      'paid_at': payment.paidAt.toUtc().toIso8601String(),
      'wallet_name': payment.walletName,
    }),
  );

  @override
  Future<Result<void, Exception>> deletePayment(String id) =>
      _write((db) => db.delete(_payments, where: 'id = ?', whereArgs: [id]));

  @override
  Future<Result<bool, Exception>> restoreWalletLink(
    String debtId,
    String walletName, {
    String? paymentId,
  }) async {
    try {
      final db = await _database.database;
      final updated = await db.update(
        paymentId == null ? _debts : _payments,
        {'wallet_name': walletName},
        where: paymentId == null
            ? 'id = ? AND wallet_name IS NULL'
            : 'debt_id = ? AND id = ? AND wallet_name IS NULL',
        whereArgs: [debtId, ?paymentId],
      );
      if (updated > 0) notifyListeners();
      return Ok(updated > 0);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> detachWallets() => _write((db) async {
    await db.update(_debts, {'wallet_name': null});
    await db.update(_payments, {'wallet_name': null});
  });
}
