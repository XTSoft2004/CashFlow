import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/domain/repositories/wallet_transfer_repository.dart';

class SqliteWalletTransferRepository extends ChangeNotifier
    implements WalletTransferRepository {
  SqliteWalletTransferRepository({required this._database});

  final AppDatabase _database;

  static const _table = 'wallet_transfers';

  @override
  Future<Result<List<WalletTransfer>, Exception>> fetchTransfers() async {
    try {
      final db = await _database.database;
      final rows = await db.query(_table, orderBy: 'occurred_at DESC');
      return Ok([
        for (final r in rows)
          WalletTransfer(
            id: r['id']! as String,
            fromWallet: r['from_wallet']! as String,
            toWallet: r['to_wallet']! as String,
            amount: r['amount']! as int,
            occurredAt: DateTime.parse(r['occurred_at']! as String).toLocal(),
            note: r['note'] as String?,
          ),
      ]);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> addTransfer(WalletTransfer transfer) async {
    try {
      final db = await _database.database;
      await db.insert(_table, {
        'id': transfer.id,
        'from_wallet': transfer.fromWallet,
        'to_wallet': transfer.toWallet,
        'amount': transfer.amount,
        // UTC, so text order is time order.
        'occurred_at': transfer.occurredAt.toUtc().toIso8601String(),
        'note': transfer.note,
      });
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteTransfer(String id) async {
    try {
      final db = await _database.database;
      await db.delete(_table, where: 'id = ?', whereArgs: [id]);
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteAllTransfers() async {
    try {
      final db = await _database.database;
      await db.delete(_table);
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }
}
