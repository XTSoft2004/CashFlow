import 'package:cash_flow/core/utils/debt_reminders.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_debt_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_debt_repository.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/domain/repositories/debt_repository.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
import 'package:cash_flow/ui/features/debt/views/debt_book_screen.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_card.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_labels.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  Debt loan(
    String id, {
    DebtDirection direction = DebtDirection.lent,
    int amount = 2000000,
    String? wallet = 'Vietcombank',
    DateTime? due,
    List<DebtPayment> payments = const [],
  }) => Debt(
    id: id,
    person: 'Minh',
    direction: direction,
    amount: amount,
    startedAt: DateTime(2026, 12, 1, 8),
    dueDate: due,
    walletName: wallet,
    payments: payments,
  );

  DebtPayment pay(String id, int amount, {String? wallet = 'Tiền mặt'}) =>
      DebtPayment(
        id: id,
        amount: amount,
        paidAt: DateTime(2026, 12, 10, 8),
        walletName: wallet,
      );

  SettingsViewModel settingsFor(DebtRepository debts) => SettingsViewModel(
    repository: InMemoryCashEntryRepository(
      storage: LocalCashStorageService(),
    ),
    debtRepository: debts,
  );

  for (final stored in [true, false]) {
    test('loans move balances only (${stored ? 'SQLite' : 'memory'})', () async {
      final DebtRepository repository;
      if (stored) {
        final db = AppDatabase(
          factory: databaseFactoryFfi,
          dbPath: inMemoryDatabasePath,
        );
        addTearDown(db.close);
        repository = SqliteDebtRepository(database: db);
      } else {
        repository = InMemoryDebtRepository();
      }
      final settings = settingsFor(repository);
      final debts = DebtViewModel(repository: repository);
      addTearDown(settings.dispose);
      addTearDown(debts.dispose);
      await settings.load();
      await debts.load();
      final before = settings.state.walletBalances;
      final entries = settings.state.entries;
      int change(String wallet) =>
          settings.state.walletBalances[wallet]! - before[wallet]!;

      await debts.saveDebt(loan('a', due: DateTime(2026, 12, 31)));
      await pumpEventQueue();
      expect(change('Vietcombank'), -2000000);

      await debts.addPayment('a', pay('p1', 500000));
      await debts.addPayment('a', pay('p2', 300000, wallet: null));
      await pumpEventQueue();
      expect(change('Tiền mặt'), 500000);
      expect(debts.state.byId('a')!.remaining, 1200000);
      expect(debts.state.byId('a')!.dueDate, DateTime(2026, 12, 31));

      // More than what is left is refused.
      expect(
        (await debts.addPayment('a', pay('p3', 1200001))).isOk,
        isFalse,
      );

      // Editing the loan keeps its payments.
      await debts.saveDebt(loan('a', amount: 3000000));
      expect(debts.state.byId('a')!.paid, 800000);

      await debts.saveDebt(
        loan('b', direction: DebtDirection.borrowed, wallet: 'MoMo'),
      );
      await pumpEventQueue();
      expect(change('MoMo'), 2000000);
      expect(debts.state.outstanding(DebtDirection.lent), 2200000);
      expect(debts.state.outstanding(DebtDirection.borrowed), 2000000);

      await debts.deletePayment('p1');
      await debts.deleteDebt('b');
      await pumpEventQueue();
      expect(change('Tiền mặt'), 0);
      expect(change('MoMo'), 0);
      expect(settings.state.entries, entries);

      // Clearing transactions zeroes balances but keeps who owes whom.
      await settings.clearAllTransactions();
      expect(settings.state.walletBalances['Vietcombank'], 0);
      await debts.load();
      expect(debts.state.byId('a')!.remaining, 2700000);
    });
  }

  test('the ledger follows the debt book', () async {
    final repository = InMemoryDebtRepository();
    final ledger = TransactionsViewModel(
      repository: InMemoryCashEntryRepository(
        storage: LocalCashStorageService(),
      ),
      debtRepository: repository,
    );
    addTearDown(ledger.dispose);
    await ledger.load();
    final entries = ledger.state.allEntries;
    await repository.saveDebt(loan('a'));
    await repository.addPayment('a', pay('p', 500000));
    await pumpEventQueue();
    List<String> shown() => [
      for (final m in ledger.state.filteredDebtMoves) m.id,
    ];
    expect(shown(), ['p', 'a']);
    expect(ledger.state.allEntries, entries);
    expect(
      ledger.state.groupedByDay[DateTime(2026, 12, 10)]!
          .where((i) => i.debt != null),
      hasLength(1),
    );

    ledger.updateFilter(const TransactionFilter(walletName: 'Vietcombank'));
    expect(shown(), ['a']);
    ledger.updateFilter(const TransactionFilter(searchQuery: 'minh'));
    expect(shown(), ['p', 'a']);
    ledger.updateFilter(const TransactionFilter(type: CashEntryType.expense));
    expect(shown(), isEmpty);
    ledger.resetFilter();

    await repository.deleteDebt('a');
    await pumpEventQueue();
    expect(shown(), isEmpty);
  });

  test('entries, transfers and loans interleave newest first', () {
    DateTime at(int hour) => DateTime(2026, 12, 10, hour);
    CashEntry entry(int hour) => CashEntry(
      id: 'e$hour',
      title: 'e',
      amount: 1,
      type: CashEntryType.expense,
      category: 'Ăn uống',
      occurredAt: at(hour),
    );
    WalletTransfer transfer(int hour) => WalletTransfer(
      id: 't$hour',
      fromWallet: 'A',
      toWallet: 'B',
      amount: 1,
      occurredAt: at(hour),
    );
    final items = mergeLedger(
      [entry(12), entry(8)],
      [transfer(11), transfer(7)],
      [
        DebtMove(loan('x'), pay('d', 1)),
        DebtMove(loan('first')),
      ],
    );
    // The payment is at 8:00 too: the entry goes first on a tie.
    expect(
      items.map((i) => i.entry?.id ?? i.transfer?.id ?? i.debt!.id),
      ['e12', 't11', 'e8', 'd', 't7', 'first'],
    );
  });

  test('a version 4 database gains the debt tables on upgrade', () async {
    final path = '${await databaseFactoryFfi.getDatabasesPath()}/debt_up.db';
    await databaseFactoryFfi.deleteDatabase(path);
    addTearDown(() => databaseFactoryFfi.deleteDatabase(path));
    final old = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 4,
        onCreate: (db, _) =>
            db.execute('CREATE TABLE cash_entries (id TEXT PRIMARY KEY)'),
      ),
    );
    await old.close();
    final db = AppDatabase(factory: databaseFactoryFfi, dbPath: path);
    addTearDown(db.close);
    final repository = SqliteDebtRepository(database: db);
    expect((await repository.saveDebt(loan('a'))).isOk, isTrue);
  });

  test('reminders come the day before and on the day, while unpaid', () {
    final now = DateTime(2026, 12, 30, 12);
    List<DebtReminder> from(List<Debt> debts, {bool hide = false}) =>
        debtReminders(debts, now: now, hideAmounts: hide);

    final both = from([loan('a', due: DateTime(2027, 1, 1))]);
    expect(both.map((r) => r.at), [
      DateTime(2026, 12, 31, 9),
      DateTime(2027, 1, 1, 9),
    ]);
    expect(both.first.title, 'Ngày mai Minh hẹn trả bạn');
    expect(both.last.body, contains('2.000.000'));
    expect(
      from([loan('a', due: DateTime(2027, 1, 1))], hide: true).last.body,
      isNot(contains('2.000.000')),
    );

    expect(from([loan('a')]), isEmpty);
    expect(from([loan('a', due: DateTime(2026, 12, 30))]), isEmpty);
    expect(
      from([
        loan('a', due: DateTime(2027, 1, 1), payments: [pay('p', 2000000)]),
      ]),
      isEmpty,
    );
  });

  test('due labels count calendar days', () {
    final now = DateTime(2026, 12, 30, 23);
    String label(DateTime? due) => loan('a', due: due).dueLabel(now);
    expect(label(DateTime(2026, 12, 27)), 'Quá hạn 3 ngày');
    expect(label(DateTime(2026, 12, 30)), 'Hẹn hôm nay');
    expect(label(DateTime(2026, 12, 31)), 'Hẹn ngày mai');
    expect(label(DateTime(2027, 1, 9)), 'Còn 10 ngày');
    expect(label(null), 'Không hẹn ngày');
  });

  test('saving a dated loan hands its reminders to Android', () async {
    const channel = MethodChannel('com.xtsoft.cashflow/notifications');
    final sent = <List<Object?>>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'scheduleDebtReminders') {
        sent.add(call.arguments as List<Object?>);
      }
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final vm = DebtViewModel(repository: InMemoryDebtRepository());
    addTearDown(vm.dispose);
    await vm.load();
    final due = DateTime.now().add(const Duration(days: 5));
    await vm.saveDebt(loan('a', due: due));
    await pumpEventQueue();
    expect(sent.last, hasLength(2));
    await vm.addPayment('a', pay('p', 2000000));
    await pumpEventQueue();
    expect(sent.last, isEmpty);
  });

  for (final (size, scale) in [
    (const Size(448, 997), 1.0),
    (const Size(320, 568), 2.0),
  ]) {
    testWidgets('lend, take part back, then all ($size ×$scale)', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = InMemoryDebtRepository();
      final settings = settingsFor(repository);
      final debts = DebtViewModel(repository: repository);
      addTearDown(settings.dispose);
      addTearDown(debts.dispose);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: DebtBookScreen(
            viewModel: debts,
            settingsViewModel: settings,
            categoryTagRepository: InMemoryCategoryTagRepository(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có khoản vay nào'), findsOneWidget);

      await tester.tap(find.byTooltip('Ghi khoản vay'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(find.text('Vui lòng nhập số tiền lớn hơn 0.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '2000000');
      await tester.scrollUntilVisible(
        find.text('Ai vay?'),
        80,
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Ai vay?'),
        'Minh',
      );
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(debts.state.open.single.remaining, 2000000);

      Future<void> repay({required bool half}) async {
        await tester.ensureVisible(find.text('Ghi lần trả').first);
        await tester.tap(find.text('Ghi lần trả').first);
        await tester.pumpAndSettle();
        if (half) {
          await tester.ensureVisible(find.text('Một nửa'));
          await tester.tap(find.text('Một nửa'));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text('Ghi lần trả').last);
        await tester.pumpAndSettle(const Duration(seconds: 1));
        await tester.pumpAndSettle(const Duration(seconds: 3));
      }

      // Ốc's reaction closes by itself.
      await tester.pumpAndSettle(const Duration(seconds: 3));
      await tester.ensureVisible(find.byType(DebtCard));
      await tester.tap(find.byType(DebtCard));
      await tester.pumpAndSettle();
      await repay(half: true);
      expect(debts.state.open.single.remaining, 1000000);
      await repay(half: false);
      expect(debts.state.open, isEmpty);
      expect(debts.state.settled, hasLength(1));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle(const Duration(seconds: 3));
    });
  }
}
