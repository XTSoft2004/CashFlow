import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cash_flow/data/services/imap_email_sync_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/sqlite_budget_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/sqlite_category_tag_repository.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/data/repositories/in_memory_budget_repository.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/models/tag_item.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';

T _unwrap<T>(Result<T, Exception> res) =>
    res.when(ok: (v) => v, err: (e) => throw e);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(factory: databaseFactoryFfi, dbPath: inMemoryDatabasePath);
    await db.database;
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'SqliteCashEntryRepository persists add, update, fetch, and delete',
    () async {
      final repo = SqliteCashEntryRepository(database: db);

      final initial = await repo.fetchEntries();
      expect(_unwrap(initial), isEmpty);

      final entry = CashEntry(
        id: 'tx-1',
        title: 'Cà phê sáng',
        amount: 45000,
        type: CashEntryType.expense,
        category: 'Food',
        occurredAt: DateTime(2026, 12, 11, 8, 30),
        note: 'Quán quen',
        photoPaths: const ['/tmp/receipt.jpg'],
        latitude: 16.4529,
        longitude: 107.5988,
        locationName: 'Huế',
        walletName: 'MoMo',
        tags: const ['cafe', 'sáng'],
        source: CashEntrySource.manual,
      );

      expect((await repo.addEntry(entry)).isOk, isTrue);

      // Verify persistence via a fresh repository instance
      final freshRepo = SqliteCashEntryRepository(database: db);
      final fetched = _unwrap(await freshRepo.fetchEntries());
      expect(fetched, hasLength(1));
      expect(fetched.first.title, 'Cà phê sáng');
      expect(fetched.first.amount, 45000);
      expect(fetched.first.photoPaths, ['/tmp/receipt.jpg']);
      expect(fetched.first.tags, ['cafe', 'sáng']);
      expect(fetched.first.latitude, 16.4529);
      expect(fetched.first.walletName, 'MoMo');

      await freshRepo.updateEntry(
        entry.copyWith(amount: 55000, title: 'Cà phê + bánh'),
      );
      final afterUpdate = _unwrap(await freshRepo.fetchEntries());
      expect(afterUpdate.first.amount, 55000);
      expect(afterUpdate.first.title, 'Cà phê + bánh');

      await freshRepo.deleteEntry('tx-1');
      final afterDelete = _unwrap(await freshRepo.fetchEntries());
      expect(afterDelete, isEmpty);
    },
  );

  test('SQLite commits each source event once under concurrent replay, even after deletion', () async {
    final repo = SqliteCashEntryRepository(database: db);
    final entry = CashEntry(
      id: 'a',
      title: 'Incoming',
      amount: 100000,
      type: CashEntryType.income,
      category: 'Other',
      occurredAt: DateTime(2026, 12),
      walletName: 'Vietcombank',
      source: CashEntrySource.bankNotification,
    );
    final outcomes = await Future.wait([
      repo.commitAutoImport(entry: entry, eventKeys: ['same-source-id']),
      repo.commitAutoImport(
        entry: entry.copyWith(id: 'b'),
        eventKeys: ['same-source-id'],
      ),
    ]);
    expect(
      outcomes.map((result) => _unwrap(result).wasDuplicate),
      unorderedEquals([true, false]),
    );
    expect(_unwrap(await repo.fetchEntries()), hasLength(1));
    await repo.deleteEntry(_unwrap(outcomes.first).entry.id);
    final replay = await SqliteCashEntryRepository(database: db)
        .commitAutoImport(entry: entry, eventKeys: ['same-source-id']);
    expect(_unwrap(replay).wasDuplicate, isTrue);
    expect(_unwrap(await repo.fetchEntries()), isEmpty);
  });

  test(
    'notification is acknowledged only after a successful SQLite commit',
    () async {
      final repo = SqliteCashEntryRepository(database: db);
      final sql = await db.database;
      await sql.execute(
        'CREATE TRIGGER refuse_import BEFORE INSERT ON cash_entries '
        "BEGIN SELECT RAISE(ABORT, 'test write failure'); END",
      );
      final bridge = _QueueBridge([
        RawBankNotification(
          packageName: 'com.VCB',
          title: 'Biến động',
          body: 'TK 1234 ghi có +80.000 VND',
          eventId: 'retry',
          receivedAt: DateTime(2026, 12),
        ),
      ]);
      final vm = AutoSyncViewModel(
        repository: repo,
        budgetRepository: InMemoryBudgetRepository(),
        notificationBridge: bridge,
        emailAvailable: false,
      );
      addTearDown(vm.dispose);
      await vm.startListeningNotifications();
      expect(bridge.acknowledged, isEmpty);
      expect(await sql.query('bank_import_events'), isEmpty);
      expect(_unwrap(await repo.fetchEntries()), isEmpty);
      await sql.execute('DROP TRIGGER refuse_import');
      await vm.startListeningNotifications();
      expect(bridge.acknowledged, ['retry']);
      expect(_unwrap(await repo.fetchEntries()).single.amount, 80000);
    },
  );

  test(
    'only a matching expense closes a QR draft and Gmail push awaits review',
    () async {
      final repo = SqliteCashEntryRepository(database: db);
      final now = DateTime(2026, 12, 14, 9, 5);
      final draft = CashEntry(
        id: 'qr-pending-a',
        title: 'QR',
        amount: 80000,
        type: CashEntryType.expense,
        category: 'Other',
        occurredAt: now,
        walletName: 'Vietcombank',
        source: CashEntrySource.vietQr,
        isPending: true,
      );
      _unwrap(await repo.addEntry(draft));
      final bridge = _QueueBridge([
        RawBankNotification(
          packageName: 'com.VCB',
          title: 'Biến động',
          body: 'TK 1234 ghi có +80.000 VND',
          eventId: 'income',
          receivedAt: now.add(const Duration(minutes: 1)),
        ),
        RawBankNotification(
          packageName: 'com.google.android.gm',
          title: 'Vietcombank',
          body: 'TK 1234 chi -80.000 VND',
          eventId: 'gmail-preview',
          receivedAt: now.add(const Duration(minutes: 2)),
        ),
      ]);
      final vm = AutoSyncViewModel(
        repository: repo,
        budgetRepository: InMemoryBudgetRepository(),
        notificationBridge: bridge,
        emailAvailable: false,
      );
      addTearDown(vm.dispose);
      await vm.startListeningNotifications();
      final review = (await vm.pendingImportReviews()).single;
      expect(review.isPending, isTrue);
      var entries = _unwrap(await repo.fetchEntries());
      expect(
        entries.firstWhere((item) => item.id == draft.id).isPending,
        isTrue,
      );
      expect(
        entries.where((item) => !item.isPending).single.type,
        CashEntryType.income,
      );

      bridge.queue.add(
        RawBankNotification(
          packageName: 'com.VCB',
          title: 'Biến động',
          body: 'TK 1234 ghi nợ -80.000 VND',
          eventId: 'expense',
          receivedAt: now.add(const Duration(minutes: 3)),
        ),
      );
      await vm.startListeningNotifications();
      entries = _unwrap(await repo.fetchEntries());
      expect(
        entries.firstWhere((item) => item.id == draft.id).isPending,
        isFalse,
      );
    },
  );

  test(
    'migrates legacy IMAP secrets out of SQLite and removes them on disconnect',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      const secure = FlutterSecureStorage();
      final imap = ImapEmailSyncService(database: db, secrets: secure);
      final sql = await db.database;
      await sql.insert('app_settings', {
        'key': 'wallet_gmail_configs_v1',
        'value': jsonEncode({
          'Timo': {
            'walletName': 'Timo',
            'method': 'imap',
            'email': 'test@example.org',
            'enabled': true,
            'appPassword': 'local-test-secret',
          },
        }),
      });
      expect(
        (await imap.loadAllWalletConfigs())['Timo']?.appPassword,
        'local-test-secret',
      );
      final rows = await sql.query(
        'app_settings',
        where: 'key = ?',
        whereArgs: ['wallet_gmail_configs_v1'],
      );
      expect(rows.single['value'], isNot(contains('local-test-secret')));
      expect(await secure.read(key: 'bank-imap:Timo'), 'local-test-secret');
      await imap.removeWalletConfig('Timo');
      expect(await secure.read(key: 'bank-imap:Timo'), isNull);
    },
  );

  test('shares ledger reads and invalidates the cached snapshot across repository instances', () async {
    final reader = SqliteCashEntryRepository(database: db);
    final writer = SqliteCashEntryRepository(database: db);
    final sql = await db.database;
    final batch = sql.batch();
    for (var i = 0; i < 520; i++) {
      batch.insert('cash_entries', {
        'id': '$i',
        'title': 'Sample',
        'amount': i + 1,
        'type': 'income',
        'category': 'Other',
        'occurred_at': DateTime(2026, 12, 14).toIso8601String(),
        'photo_paths': '[]',
        'wallet_name': 'Vietcombank',
        'tags': '[]',
        'source': 'manual',
      });
    }
    await batch.commit(noResult: true);
    final first = reader.fetchEntries();
    expect(reader.fetchEntries(), same(first));
    final entries = _unwrap(await first);
    expect(entries, hasLength(520));
    expect(_unwrap(await reader.fetchEntries()), same(entries));
    await writer.deleteEntry('519');
    final after = _unwrap(await reader.fetchEntries());
    expect(after, hasLength(519));
    expect(after.any((entry) => entry.id == '519'), isFalse);
    expect(entries, hasLength(520));
  });

  test(
    'continues to a second notification page and keeps failed rows retryable',
    () async {
      final repo = SqliteCashEntryRepository(database: db);
      final sql = await db.database;
      await sql.execute(
        'CREATE TRIGGER refuse_first BEFORE INSERT ON cash_entries '
        "WHEN NEW.amount = 1000 BEGIN SELECT RAISE(ABORT, 'test write failure'); END",
      );
      final now = DateTime(2026, 12, 14, 9);
      final bridge = _QueueBridge([
        for (var i = 0; i < 67; i++)
          RawBankNotification(
            packageName: 'com.VCB',
            title: 'Biến động số dư',
            body: 'TK 00001234 +${100000 + i} VND',
            eventId: 'event-$i',
            receivedAt: now.add(Duration(seconds: i)),
          ),
      ]);
      bridge.queue[0] = RawBankNotification(
        packageName: 'com.VCB',
        title: 'Biến động số dư',
        body: 'TK 00001234 +1.000 VND',
        eventId: 'event-0',
        receivedAt: now,
      );
      final vm = AutoSyncViewModel(
        repository: repo,
        budgetRepository: InMemoryBudgetRepository(),
        notificationBridge: bridge,
        emailAvailable: false,
      );
      addTearDown(vm.dispose);
      await vm.startListeningNotifications();
      expect(bridge.acknowledged, hasLength(66));
      expect(bridge.queue.single.eventId, 'event-0');
      expect(_unwrap(await repo.fetchEntries()), hasLength(66));
      await sql.execute('DROP TRIGGER refuse_first');
      await vm.startListeningNotifications();
      expect(_unwrap(await repo.fetchEntries()), hasLength(67));
    },
  );

  test('uses indexed month and day ranges for widget totals without counting pending rows', () async {
    final repo = SqliteCashEntryRepository(database: db);
    final expense = CashEntry(
      id: 'today',
      title: 'Food',
      amount: 17000,
      type: CashEntryType.expense,
      category: 'Food',
      occurredAt: DateTime(2026, 12, 14, 12),
    );
    for (final entry in [
      expense,
      expense.copyWith(id: 'yesterday', occurredAt: DateTime(2026, 12, 13)),
      expense.copyWith(id: 'income', type: CashEntryType.income, amount: 59000),
      expense.copyWith(id: 'pending', isPending: true, amount: 500000),
      expense.copyWith(
        id: 'november',
        occurredAt: DateTime(2026, 11, 30, 23, 59),
      ),
      expense.copyWith(id: 'january', occurredAt: DateTime(2027, 1)),
    ]) {
      _unwrap(await repo.addEntry(entry));
    }
    final totals = _unwrap(
      await repo.fetchPeriodTotals(DateTime(2026, 12, 14)),
    );
    expect(totals, (
      todayCount: 2,
      todayExpense: 17000,
      monthExpense: 34000,
      monthIncome: 59000,
    ));
  });

  test(
    'SqliteBudgetRepository seeds defaults and persists save/delete',
    () async {
      final repo = SqliteBudgetRepository(database: db);
      final seeded = _unwrap(await repo.fetchBudgets());
      expect(seeded, hasLength(1));

      await repo.saveBudget(
        const BudgetLimit(
          id: 'budget-coffee',
          category: 'Coffee',
          limitAmount: 500000,
        ),
      );
      final afterSave = _unwrap(await repo.fetchBudgets());
      expect(afterSave, hasLength(2));
      expect(
        afterSave
            .firstWhere((BudgetLimit b) => b.id == 'budget-coffee')
            .limitAmount,
        500000,
      );

      await repo.deleteBudget('budget-coffee');
      final afterDelete = _unwrap(await repo.fetchBudgets());
      expect(afterDelete, hasLength(1));
    },
  );

  test(
    'SqliteCategoryTagRepository seeds defaults and persists CRUD',
    () async {
      final repo = SqliteCategoryTagRepository(database: db);
      addTearDown(repo.dispose);

      final cats = _unwrap(await repo.fetchCategories());
      final tags = _unwrap(await repo.fetchTags());
      final wallets = _unwrap(await repo.fetchWallets());
      expect(cats, isNotEmpty);
      expect(tags, isNotEmpty);
      expect(wallets, isNotEmpty);

      await repo.addCategory(
        const CategoryItem(
          id: 'cat-1',
          key: 'Coffee',
          name: 'Cà phê',
          iconKey: 'coffee',
          colorValue: 0xFFB45309,
        ),
      );
      await repo.addTag(
        const TagItem(id: 'tag-1', name: 'team', iconKey: 'star'),
      );
      await repo.addWallet(
        const WalletItem(
          id: 'w-1',
          name: 'ACB',
          iconKey: 'creditCard',
          colorValue: 0xFF1B4D3E,
        ),
      );

      final freshRepo = SqliteCategoryTagRepository(database: db);
      addTearDown(freshRepo.dispose);
      await freshRepo.fetchCategories();
      await freshRepo.fetchTags();
      await freshRepo.fetchWallets();

      expect(freshRepo.currentCategories.any((c) => c.id == 'cat-1'), isTrue);
      expect(freshRepo.currentTags.any((t) => t.id == 'tag-1'), isTrue);
      expect(freshRepo.currentWallets.any((w) => w.id == 'w-1'), isTrue);
    },
  );

  test('AppSettingsStorage persists theme and privacy preferences', () async {
    final storage = AppSettingsStorage(database: db);
    await storage.save('themeMode', ThemeMode.dark.name);
    await storage.save('biometricLockEnabled', 'true');
    await storage.save('hideAmountOnLaunch', 'true');
    await storage.save('hideAmountInNotifications', 'false');

    final loaded = await storage.load();
    expect(loaded.themeMode, ThemeMode.dark);
    expect(loaded.biometricLockEnabled, isTrue);
    expect(loaded.hideAmountOnLaunch, isTrue);
    expect(loaded.hideAmountInNotifications, isFalse);
  });
}

class _QueueBridge extends BankNotificationBridge {
  _QueueBridge(this.queue);

  final List<RawBankNotification> queue;
  final acknowledged = <String>[];

  @override
  Stream<RawBankNotification> get notifications => const Stream.empty();

  @override
  Future<List<RawBankNotification>> pendingPage({
    RawBankNotification? after,
  }) async {
    int compare(RawBankNotification a, RawBankNotification b) {
      final byTime = (a.receivedAt?.millisecondsSinceEpoch ?? 0).compareTo(
        b.receivedAt?.millisecondsSinceEpoch ?? 0,
      );
      return byTime == 0
          ? (a.eventId ?? '').compareTo(b.eventId ?? '')
          : byTime;
    }

    final ordered = List<RawBankNotification>.of(queue)..sort(compare);
    return ordered
        .where((item) => after == null || compare(item, after) > 0)
        .take(BankNotificationBridge.pendingPageSize)
        .toList();
  }

  @override
  Future<void> acknowledgeAll(List<String> eventIds) async {
    acknowledged.addAll(eventIds);
    queue.removeWhere((item) => eventIds.contains(item.eventId));
  }
}
