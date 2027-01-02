import 'dart:io';

import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/sqlite_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_debt_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_wallet_transfer_repository.dart';
import 'package:cash_flow/data/services/database_backup_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/calendar_day_cell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _transfers =
    'CREATE TABLE wallet_transfers (id TEXT PRIMARY KEY, from_wallet TEXT NOT '
    'NULL, to_wallet TEXT NOT NULL, amount INTEGER NOT NULL, occurred_at TEXT '
    'NOT NULL, note TEXT)';
const _debts =
    'CREATE TABLE debts (id TEXT PRIMARY KEY, person TEXT NOT NULL, direction '
    'TEXT NOT NULL, amount INTEGER NOT NULL, started_at TEXT NOT NULL, '
    'due_date TEXT, wallet_name TEXT, note TEXT)';
const _payments =
    'CREATE TABLE debt_payments (id TEXT PRIMARY KEY, debt_id TEXT NOT NULL, '
    'amount INTEGER NOT NULL, paid_at TEXT NOT NULL, wallet_name TEXT)';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('cf_merge_'));
  tearDown(() => dir.deleteSync(recursive: true));

  AppDatabase open(String name) {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      dbPath: '${dir.path}/$name.db',
    );
    addTearDown(db.close);
    return db;
  }

  /// A phone as an earlier version left it, holding one transaction.
  Future<void> leave(
    String name,
    int version, {
    bool toWallet = false,
    List<String> then = const [],
  }) async {
    final db = await databaseFactoryFfi.openDatabase(
      '${dir.path}/$name.db',
      options: OpenDatabaseOptions(
        version: version,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE cash_entries (id TEXT PRIMARY KEY, title TEXT NOT '
            'NULL, amount INTEGER NOT NULL, type TEXT NOT NULL, category TEXT '
            'NOT NULL, occurred_at TEXT NOT NULL, note TEXT, photo_paths TEXT '
            'NOT NULL, latitude REAL, longitude REAL, location_name TEXT, '
            'wallet_name TEXT NOT NULL, ${toWallet ? 'to_wallet_name TEXT, ' : ''}'
            'tags TEXT NOT NULL, source TEXT NOT NULL, is_pending INTEGER NOT '
            'NULL DEFAULT 0)',
          );
          await db.execute(
            'INSERT INTO cash_entries (id, title, amount, type, category, '
            "occurred_at, photo_paths, wallet_name, ${toWallet ? 'to_wallet_name, ' : ''}"
            "tags, source) VALUES ('e1', 'Rút tiền', 500000, "
            "'${toWallet ? 'transfer' : 'expense'}', 'Food', "
            "'2026-12-20T03:00:00.000Z', '[]', 'ACB', "
            "${toWallet ? "'MoMo', " : ''}'[]', 'manual')",
          );
          for (final statement in then) {
            await db.execute(statement);
          }
        },
      ),
    );
    await db.close();
  }

  Future<void> expectUsable(AppDatabase db) async {
    final entries = SqliteCashEntryRepository(database: db);
    final old = (await entries.fetchEntries()).when(
      ok: (list) => list.single,
      err: (e) => throw e,
    );
    expect(old.title, 'Rút tiền');
    expect((await entries.addEntry(old.copyWith(id: 'e2'))).isOk, isTrue);
    final transfers = SqliteWalletTransferRepository(database: db);
    expect((await transfers.addTransfer(_transfer)).isOk, isTrue);
    final debts = SqliteDebtRepository(database: db);
    expect((await debts.saveDebt(_debt)).isOk, isTrue);
    expect((await debts.addPayment('d1', _payment)).isOk, isTrue);
  }

  test('a phone on the GitHub version 4 upgrades with its transfer', () async {
    await leave('github', 4, toWallet: true);
    final db = open('github');
    final entry = (await SqliteCashEntryRepository(
      database: db,
    ).fetchEntries()).when(ok: (l) => l.single, err: (e) => throw e);
    expect(entry.type, CashEntryType.transfer);
    expect(entry.toWalletName, 'MoMo');
    await expectUsable(db);
  });

  test('a phone on the redesign version 4 or 5 keeps its moves', () async {
    const row =
        "INSERT INTO wallet_transfers VALUES ('t0', 'ACB', 'MoMo', 70000, "
        "'2026-12-21T03:00:00.000Z', NULL)";
    await leave('four', 4, then: [_transfers, row]);
    await leave('five', 5, then: [
      _transfers,
      row,
      _debts,
      _payments,
      "INSERT INTO debts VALUES ('d0', 'Lan', 'lent', 90000, "
          "'2026-12-22T03:00:00.000Z', NULL, NULL, NULL)",
    ]);
    for (final name in ['four', 'five']) {
      final db = open(name);
      await expectUsable(db);
      final transfers = await SqliteWalletTransferRepository(
        database: db,
      ).fetchTransfers();
      expect(
        transfers.when(ok: (l) => l.map((t) => t.id), err: (e) => throw e),
        containsAll(['t0', 't1']),
      );
    }
    final debts = await SqliteDebtRepository(
      database: open('five'),
    ).fetchDebts();
    expect(
      debts.when(ok: (l) => l.map((d) => d.id), err: (e) => throw e),
      containsAll(['d0', 'd1']),
    );
  });

  test('version 2 still upgrades', () async {
    await leave('two', 2);
    await expectUsable(open('two'));
  });

  test('the JSON backup brings back transfers and loans', () async {
    final db = open('backup');
    await SqliteWalletTransferRepository(database: db).addTransfer(_transfer);
    final debts = SqliteDebtRepository(database: db);
    await debts.saveDebt(_debt);
    await debts.addPayment('d1', _payment);
    final service = DatabaseBackupService(
      database: db,
      backupDirResolver: () async => '${dir.path}/backups',
      downloadsSaver: (_, _) async => null,
    );
    final backup = (await service.createPreUpdateBackup(
      appVersion: '1.0.0',
    )).when(ok: (b) => b, err: (e) => throw e);

    final other = open('other');
    final restored = await DatabaseBackupService(
      database: other,
    ).restoreFromJsonBackup(backup.jsonPath!);
    expect(restored.isOk, isTrue);
    final transfers = await SqliteWalletTransferRepository(
      database: other,
    ).fetchTransfers();
    expect(
      transfers.when(ok: (l) => l, err: (e) => throw e),
      [_transfer],
    );
    final loan = (await SqliteDebtRepository(
      database: other,
    ).fetchDebts()).when(ok: (l) => l.single, err: (e) => throw e);
    expect(loan.remaining, 150000);
  });

  test('a transfer saved as a transaction is neither income nor expense', () {
    final now = DateTime(2026, 12, 20, 10);
    final entry = CashEntry(
      id: 'e1',
      title: 'Rút tiền',
      amount: 500000,
      type: CashEntryType.transfer,
      category: 'Food',
      occurredAt: now,
      walletName: 'ACB',
      toWalletName: 'MoMo',
    );
    expect(dayTotals([entry]), (income: 0, expense: 0));
    final widgets = HomeWidgetSnapshot.fromData(
      entries: [entry],
      budgets: const [],
      now: now,
    );
    expect(widgets.todayIncome + widgets.monthIncome, 0);
    expect(widgets.todayExpense + widgets.monthExpense, 0);

    // The "Chuyển ví" filter finds both kinds, by either wallet.
    const filter = TransactionFilter(
      type: CashEntryType.transfer,
      walletName: 'MoMo',
    );
    expect(filter.matches(entry), isTrue);
    expect(filter.matchesTransfer(_transfer), isTrue);
    expect(
      const TransactionFilter(
        type: CashEntryType.income,
      ).matchesTransfer(_transfer),
      isFalse,
    );
  });
}

final _transfer = WalletTransfer(
  id: 't1',
  fromWallet: 'ACB',
  toWallet: 'MoMo',
  amount: 100000,
  occurredAt: DateTime(2026, 12, 21, 9),
);
final _debt = Debt(
  id: 'd1',
  person: 'Minh',
  direction: DebtDirection.lent,
  amount: 200000,
  startedAt: DateTime(2026, 12, 21, 9),
);
final _payment = DebtPayment(
  id: 'p1',
  amount: 50000,
  paidAt: DateTime(2026, 12, 22, 9),
);
