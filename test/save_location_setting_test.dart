import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/in_memory_budget_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_switch.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  InMemoryCashEntryRepository newRepo() =>
      InMemoryCashEntryRepository(storage: LocalCashStorageService());

  test('the choice is on by default and survives a restart', () async {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final storage = AppSettingsStorage(database: db);
    SettingsViewModel open() {
      final vm = SettingsViewModel(
        repository: newRepo(),
        settingsStorage: storage,
      );
      addTearDown(vm.dispose);
      return vm;
    }

    final first = open();
    expect(await first.shouldSaveLocation(), isTrue);
    await first.load();
    expect(first.state.saveLocation, isTrue);
    first.toggleSaveLocation(false);
    expect(await first.shouldSaveLocation(), isFalse);

    // Asked before load(): the stored choice already counts.
    final second = open();
    expect(await second.shouldSaveLocation(), isFalse);
    await second.load();
    expect(second.state.saveLocation, isFalse);
  });

  test('auto-recorded transactions read GPS only when allowed', () async {
    const channel = MethodChannel('flutter.baseflow.com/geolocator');
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return switch (call.method) {
        'isLocationServiceEnabled' => true,
        'checkPermission' => 2,
        'getLastKnownPosition' => {
          'latitude': 10.77,
          'longitude': 106.7,
          'timestamp': 0,
        },
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    var allowed = false;
    final vm = AutoSyncViewModel(
      repository: newRepo(),
      budgetRepository: InMemoryBudgetRepository(),
      shouldSaveLocation: () async => allowed,
    );
    addTearDown(vm.dispose);
    Future<CashEntry> record(int amount) async =>
        (await vm.recordParsedTransaction(
          ParsedBankTransaction(
            bankName: 'MoMo',
            amount: amount,
            type: CashEntryType.expense,
            rawMessage: 'GD -$amount',
          ),
          source: CashEntrySource.bankNotification,
        )).entry;

    expect((await record(41000)).hasLocation, isFalse);
    expect(calls, isEmpty);

    allowed = true;
    expect((await record(52000)).hasLocation, isTrue);
  });

  testWidgets('the add sheet follows the choice; an edit keeps its place', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 3000);
    addTearDown(tester.view.reset);
    Future<bool> locationSwitch({
      required bool saveLocation,
      CashEntry? entry,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AddTransactionSheet(
              key: UniqueKey(),
              onSave: (_) {},
              saveLocation: saveLocation,
              initialEntry: entry,
            ),
          ),
        ),
      );
      final row = find.ancestor(
        of: find.text('Vị trí GPS', skipOffstage: false),
        matching: find.byType(Row, skipOffstage: false),
      );
      return tester
          .widget<AppSwitch>(
            find.descendant(
              of: row.first,
              matching: find.byType(AppSwitch, skipOffstage: false),
              skipOffstage: false,
            ),
          )
          .value;
    }

    expect(await locationSwitch(saveLocation: true), isTrue);
    expect(await locationSwitch(saveLocation: false), isFalse);
    final placed = CashEntry(
      id: 'a',
      title: 'Phở',
      amount: 50000,
      type: CashEntryType.expense,
      category: 'Food',
      occurredAt: DateTime(2026, 12, 1),
      latitude: 10.77,
      longitude: 106.7,
    );
    expect(await locationSwitch(saveLocation: false, entry: placed), isTrue);
  });
}
