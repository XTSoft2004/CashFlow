import 'dart:io';

import 'package:cash_flow/core/utils/cash_entry_csv.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/sqlite_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_category_tag_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_debt_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_wallet_transfer_repository.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

typedef _Phone = ({
  SettingsViewModel vm,
  SqliteDebtRepository debts,
  SqliteCategoryTagRepository wallets,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Future<_Phone> phone() async {
    // A file each: in-memory databases are shared between "phones".
    final dir = Directory.systemTemp.createTempSync('cf_backup_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      dbPath: '${dir.path}/phone.db',
    );
    final debts = SqliteDebtRepository(database: db);
    final wallets = SqliteCategoryTagRepository(database: db);
    final vm = SettingsViewModel(
      repository: SqliteCashEntryRepository(database: db),
      transferRepository: SqliteWalletTransferRepository(database: db),
      debtRepository: debts,
      categoryTagRepository: wallets,
      settingsStorage: AppSettingsStorage(database: db),
    );
    addTearDown(db.close);
    addTearDown(wallets.dispose);
    addTearDown(vm.dispose);
    await vm.load();
    return (vm: vm, debts: debts, wallets: wallets);
  }

  final payment = DebtPayment(
    id: 'p1',
    amount: 500000,
    paidAt: DateTime(2026, 12, 20, 9, 30),
    walletName: 'Tiền mặt',
  );

  Future<_Phone> filled() async {
    final source = await phone();
    await source.vm.repository.addEntry(
      CashEntry(
        id: 'e1',
        title: 'Lương',
        amount: 9000000,
        type: CashEntryType.income,
        category: 'Salary',
        occurredAt: DateTime(2026, 12, 1, 8),
        walletName: 'Vietcombank',
      ),
    );
    await source.vm.addTransfer(
      WalletTransfer(
        id: 't1',
        fromWallet: 'Vietcombank',
        toWallet: 'MoMo',
        amount: 700000,
        occurredAt: DateTime(2026, 12, 5, 10),
        note: ' Nạp ví, "tháng 12" ',
      ),
    );
    await source.debts.saveDebt(
      Debt(
        id: 'd1',
        person: 'Minh, em họ',
        direction: DebtDirection.lent,
        amount: 2000000,
        startedAt: DateTime(2026, 12, 10, 8),
        dueDate: DateTime(2027, 1, 9),
        walletName: 'Vietcombank',
        note: 'Sửa xe\nmáy',
      ),
    );
    await source.debts.addPayment('d1', payment);
    await source.debts.saveDebt(
      Debt(
        id: 'd2',
        person: 'Lan',
        direction: DebtDirection.borrowed,
        amount: 300000,
        startedAt: DateTime(2026, 11, 1),
      ),
    );
    await pumpEventQueue();
    await source.vm.setWalletBalance('Techcombank', -250000);
    return source;
  }

  void expectSame(SettingsState got, SettingsState want) {
    expect(got.walletBalances, want.walletBalances);
    expect(got.transfers, want.transfers);
    expect(got.entries.map((e) => e.id), want.entries.map((e) => e.id));
    String describe(Debt d) => [
      d.id,
      d.person,
      d.direction,
      d.amount,
      d.startedAt,
      d.dueDate,
      d.walletName,
      d.note,
      for (final p in d.payments) [p.id, p.amount, p.paidAt, p.walletName],
    ].join('|');
    expect(got.debts.map(describe), want.debts.map(describe));
  }

  test('a backup carries everything to a new phone, once', () async {
    final source = await filled();
    final csv = source.vm.state.exportCsv();
    final target = await phone();
    expect(target.wallets.currentWallets.map((wallet) => wallet.name), [
      'Tiền mặt',
    ]);

    // The Android side writes a byte order mark in front.
    final first = await target.vm.importCsv('\uFEFF$csv');
    expect(first, (imported: 6, skipped: 0));
    expectSame(target.vm.state, source.vm.state);
    // Saved, not only shown.
    await target.vm.load();
    expectSame(target.vm.state, source.vm.state);
    expect((await target.wallets.fetchWallets()).isOk, isTrue);
    final restored = target.wallets.currentWallets;
    expect(
      restored.map((wallet) => wallet.name),
      unorderedEquals(['Tiền mặt', 'Vietcombank', 'MoMo', 'Techcombank']),
    );

    expect(await target.vm.importCsv(csv), (imported: 0, skipped: 6));
    expectSame(target.vm.state, source.vm.state);
    expect(
      target.wallets.currentWallets.map((wallet) => wallet.id),
      restored.map((wallet) => wallet.id),
    );
  });

  test('a restore after clearing ties kept loans to their wallets', () async {
    final source = await filled();
    final before = source.vm.state;
    await source.vm.clearAllTransactions();
    expect(source.vm.state.walletBalances.values.toSet(), {0});
    expect(await source.vm.importCsv(before.exportCsv()), (
      imported: 5,
      skipped: 1,
    ));
    await pumpEventQueue();
    expectSame(source.vm.state, before);
  });

  test('a repayment cannot be moved to a different loan by the CSV', () async {
    final source = await filled();
    final csv = source.vm.state.exportCsv().replaceFirst(',d1\n', ',d2\n');
    await source.vm.clearAllTransactions();

    expect(await source.vm.importCsv(csv), (imported: 4, skipped: 2));
    final debts = source.vm.state.debts;
    final stored = debts.firstWhere((debt) => debt.id == 'd1').payments.single;
    expect(stored.id, payment.id);
    expect(stored.amount, payment.amount);
    expect(stored.walletName, isNull);
    expect(debts.firstWhere((debt) => debt.id == 'd2').payments, isEmpty);
  });

  test('duplicate repayments do not consume the remaining balance', () async {
    final source = await filled();
    final csv = source.vm.state.exportCsv();
    final paymentRow = csv
        .split('\n')
        .firstWhere((row) => row.startsWith('p1,'));
    final extra = paymentRow
        .replaceFirst('p1,', 'p2,')
        .replaceFirst(',500000,', ',1200000,');
    final target = await phone();

    expect(await target.vm.importCsv('$csv$paymentRow\n$extra\n'), (
      imported: 7,
      skipped: 1,
    ));
    final loan = target.vm.state.debts.firstWhere((debt) => debt.id == 'd1');
    expect(
      loan.payments.map((payment) => payment.id),
      unorderedEquals(['p1', 'p2']),
    );
    expect(loan.remaining, 300000);
  });

  test('a restore keeps the current wallet correction if one exists', () async {
    final source = await filled();
    await source.vm.setWalletBalance('MoMo', 800000);
    final target = await phone();
    const knownWallet = WalletItem(
      id: 'custom-bank-wallet',
      name: 'Techcombank',
      iconKey: 'coins',
      colorValue: 0xFF006600,
    );
    await target.wallets.addWallet(knownWallet);
    await target.vm.setWalletBalance('Techcombank', 100000);

    expect(await target.vm.importCsv(source.vm.state.exportCsv()), (
      imported: 6,
      skipped: 1,
    ));
    expect(target.vm.state.walletBalances['Techcombank'], 100000);
    expect(target.vm.state.walletBalances['MoMo'], 800000);
    final matching = target.wallets.currentWallets
        .where((wallet) => wallet.name == knownWallet.name)
        .single;
    expect(matching.id, knownWallet.id);
    expect(matching.iconKey, knownWallet.iconKey);
    expect(matching.colorValue, knownWallet.colorValue);
  });

  test('a loan changed since the backup keeps its changes', () async {
    final source = await filled();
    final csv = source.vm.state.exportCsv();
    await source.debts.saveDebt(
      source.vm.state.debts.firstWhere((d) => d.id == 'd1').withWallet(null),
    );
    await source.debts.deletePayment('p1');
    await source.debts.addPayment(
      'd1',
      DebtPayment(id: 'p2', amount: 1800000, paidAt: DateTime(2026, 12, 25)),
    );
    await source.vm.importCsv(csv);
    await pumpEventQueue();
    final loan = source.vm.state.debts.firstWhere((d) => d.id == 'd1');
    expect(loan.walletName, isNull);
    // The old payment no longer fits in what is left.
    expect(loan.payments.map((p) => p.id), ['p2']);
  });

  test('older files import and broken rows are left out', () {
    const old =
        'id,title,amount,type,category,wallet,occurred_at,note\n'
        'e1,Phở,60000,expense,Food,MoMo,2026-12-01T08:00:00.000,\n';
    final parsed = CashEntryCsv.parse(old);
    expect(parsed.entries.single.title, 'Phở');
    expect(parsed.debts, isEmpty);

    const broken =
        'id,title,amount,type,wallet,to_wallet,person,occurred_at\n'
        't1,,5000,transfer,MoMo,MoMo,,2026-12-01\n'
        't2,,-5,transfer,MoMo,ACB,,2026-12-01\n'
        'd1,,5000,debt_lent,MoMo,,,2026-12-01\n'
        'd2,,5000,debt_lent,MoMo,,Minh,hôm qua\n'
        'p1,,5000,debt_payment,MoMo,,Minh,2026-12-01\n';
    final none = CashEntryCsv.parse(broken);
    expect(
      [
        none.entries,
        none.transfers,
        none.debts,
        none.payments,
      ].every((l) => l.isEmpty),
      isTrue,
    );
  });

  test('other rows have no title, so older app versions skip them', () async {
    final csv = (await filled()).vm.state.exportCsv();
    final rows = csv.split('\n');
    for (final type in ['transfer', 'debt_lent', 'debt_payment']) {
      final row = rows.firstWhere((r) => r.contains(',$type,'));
      expect(row.split(',')[1], isEmpty, reason: type);
      expect(row.split(',')[3], isEmpty, reason: type);
    }
  });
}
