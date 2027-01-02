import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_wallet_transfer_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_wallet_transfer_repository.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
import 'package:cash_flow/ui/features/transactions/views/transactions_screen.dart';
import 'package:cash_flow/ui/features/transfer/views/transfer_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  InMemoryCashEntryRepository newEntries() =>
      InMemoryCashEntryRepository(storage: LocalCashStorageService());

  WalletTransfer move(String id, int amount, DateTime at) => WalletTransfer(
    id: id,
    fromWallet: 'Vietcombank',
    toWallet: 'Tiền mặt',
    amount: amount,
    occurredAt: at,
    note: 'Rút ATM',
  );

  test('a stored transfer shifts both balances and nothing else', () async {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final transfers = SqliteWalletTransferRepository(database: db);
    final vm = SettingsViewModel(
      repository: newEntries(),
      transferRepository: transfers,
    );
    addTearDown(vm.dispose);
    await vm.load();
    final before = vm.state.walletBalances;
    final entries = vm.state.entries;

    final older = move('a', 500000, DateTime(2026, 12, 1, 8));
    final newer = move('b', 200000, DateTime(2026, 12, 2, 8));
    await vm.addTransfer(newer);
    await vm.addTransfer(older);
    expect(vm.state.transfers, [newer, older]);
    var now = vm.state.walletBalances;
    expect(now['Vietcombank'], before['Vietcombank']! - 700000);
    expect(now['Tiền mặt'], before['Tiền mặt']! + 700000);
    expect(now['MoMo'], before['MoMo']);
    expect(vm.state.entries, entries);

    // A corrected balance counts transfers already made.
    await vm.setWalletBalance('Tiền mặt', 1000000);
    await vm.deleteTransfer('a');
    now = vm.state.walletBalances;
    expect(now['Tiền mặt'], 500000);

    await vm.clearAllTransactions();
    expect(vm.state.transfers, isEmpty);
    expect(vm.state.walletBalances['Vietcombank'], 0);
  });

  test('an existing version 3 database gains the transfer table', () async {
    final dir = await databaseFactoryFfi.getDatabasesPath();
    final path = '$dir/cashflow_transfer_upgrade_test.db';
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, _) async {
          await db.execute('CREATE TABLE cash_entries (id TEXT PRIMARY KEY)');
          await db.execute('CREATE TABLE app_settings (key TEXT, value TEXT)');
        },
      ),
    );
    await old.insert('app_settings', {'key': 'kept', 'value': 'yes'});
    await old.close();

    final db = AppDatabase(factory: databaseFactoryFfi, dbPath: path);
    final repository = SqliteWalletTransferRepository(database: db);
    final transfer = move('a', 1, DateTime(2026));
    expect((await repository.addTransfer(transfer)).isOk, isTrue);
    final rows = await (await db.database).query('app_settings');
    expect(rows.single['value'], 'yes');
    await db.close();
  });

  test('filters keep the transfers they can describe', () {
    final t = move('a', 200000, DateTime(2026, 12, 2, 8));
    bool shown(TransactionFilter f) =>
        f.matchesTransfer(t, now: DateTime(2026, 12, 20));
    expect(shown(const TransactionFilter()), isTrue);
    expect(shown(const TransactionFilter(walletName: 'Tiền mặt')), isTrue);
    expect(shown(const TransactionFilter(walletName: 'MoMo')), isFalse);
    expect(shown(const TransactionFilter(type: CashEntryType.income)), isFalse);
    expect(shown(const TransactionFilter(searchQuery: 'rút atm')), isTrue);
    expect(shown(const TransactionFilter(minAmount: 300000)), isFalse);
    expect(
      shown(const TransactionFilter(datePreset: DateFilterPreset.thisMonth)),
      isTrue,
    );
    expect(
      shown(const TransactionFilter(datePreset: DateFilterPreset.today)),
      isFalse,
    );
  });

  testWidgets('the ledger lists a transfer outside income and expense', (
    tester,
  ) async {
    final entries = newEntries();
    final transfers = InMemoryWalletTransferRepository();
    final settings = SettingsViewModel(
      repository: entries,
      transferRepository: transfers,
    );
    final ledger = TransactionsViewModel(
      repository: entries,
      transferRepository: transfers,
    );
    addTearDown(settings.dispose);
    addTearDown(ledger.dispose);
    await settings.load();
    final before = settings.state.walletBalances;
    await tester.pumpWidget(
      MaterialApp(home: TransactionsScreen(viewModel: ledger)),
    );
    await tester.pumpAndSettle();

    final now = DateTime.now();
    await settings.addTransfer(move('a', 200000, now));
    await tester.pumpAndSettle();
    final day = DateTime(now.year, now.month, now.day);
    final today = ledger.state.groupedByDay[day]!;
    expect(today.where((item) => item.transfer != null), hasLength(1));
    final row = find.text('Vietcombank → Tiền mặt');
    expect(row, findsOneWidget);

    // Calendar: the same transfer under its day.
    ledger.setMode(TransactionsViewMode.calendar);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.label?.startsWith('Ngày ${now.day}, ') ?? false),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(find.text('Chi tiết chuyển khoản'), findsOneWidget);
    expect(find.text('Rút ATM'), findsOneWidget);

    await tester.ensureVisible(find.text('Xoá'));
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xoá').last);
    await tester.pumpAndSettle();
    expect(ledger.state.allTransfers, isEmpty);
    expect(settings.state.walletBalances, before);
  });

  for (final (size, scale) in [
    (const Size(420, 900), 1.0),
    (const Size(320, 568), 2.0),
  ]) {
    testWidgets('the sheet swaps, validates and saves at $size x$scale', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final vm = SettingsViewModel(
        repository: newEntries(),
        transferRepository: InMemoryWalletTransferRepository(),
      );
      addTearDown(vm.dispose);
      await vm.load();
      final before = vm.state.walletBalances;

      const bank = WalletItem(
        id: 'bank',
        name: 'Vietcombank',
        iconKey: 'wallet',
        colorValue: 0xFF18764D,
      );
      final wallets = InMemoryCategoryTagRepository();

      WalletTransfer? saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => saved = await showTransferSheet(
                  context,
                  viewModel: vm,
                  categoryTagRepository: wallets,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      // A fresh install has only the cash wallet.
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Thêm ví'), findsOneWidget);
      await wallets.addWallet(bank);
      await tester.pumpAndSettle();
      expect(find.text('Thêm ví'), findsNothing);

      await tester.tap(find.bySubtype<FilledButton>());
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập số tiền lớn hơn 0.'), findsOneWidget);

      // Fullest wallet first; the button turns the direction around.
      await tester.tap(find.byTooltip('Đổi chiều chuyển'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('200k'),
        60,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.ensureVisible(find.text('200k'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('200k'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySubtype<FilledButton>());
      await tester.pumpAndSettle();

      expect(saved?.toWallet, 'Vietcombank');
      expect(saved?.amount, 200000);
      expect(
        vm.state.walletBalances['Vietcombank'],
        before['Vietcombank']! + 200000,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
