import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/settings/views/settings_wallets_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  test('an edited balance persists, moves with transactions, and clears',
      () async {
    final db = AppDatabase(
      factory: databaseFactoryFfi,
      dbPath: inMemoryDatabasePath,
    );
    addTearDown(db.close);
    final storage = AppSettingsStorage(database: db);
    final repo = InMemoryCashEntryRepository(
      storage: LocalCashStorageService(),
    );
    final vm = SettingsViewModel(repository: repo, settingsStorage: storage);
    addTearDown(vm.dispose);
    await vm.load();
    final entryCount = vm.state.entries.length;
    final momo = vm.state.walletBalances['MoMo'];

    await vm.setWalletBalance('Vietcombank', 1000000);
    await vm.setWalletBalance('Vietcombank', 3000000);
    expect(vm.state.walletBalances['Vietcombank'], 3000000);
    expect(vm.state.walletBalances['MoMo'], momo);
    expect(vm.state.entries, hasLength(entryCount));

    await repo.addEntry(
      CashEntry(
        id: 'new',
        title: 'Phở',
        amount: 50000,
        type: CashEntryType.expense,
        category: 'Food',
        occurredAt: DateTime(2026, 12, 20),
        walletName: 'Vietcombank',
      ),
    );
    final reopened = SettingsViewModel(
      repository: repo,
      settingsStorage: storage,
    );
    addTearDown(reopened.dispose);
    await reopened.load();
    expect(reopened.state.walletBalances['Vietcombank'], 2950000);

    await reopened.clearAllTransactions();
    expect(reopened.state.walletBalances['Vietcombank'], 0);
    expect((await storage.load()).walletAdjustments, isEmpty);
  });

  testWidgets('the card opens the editor and shows the new balance', (
    tester,
  ) async {
    final vm = SettingsViewModel(
      repository: InMemoryCashEntryRepository(
        storage: LocalCashStorageService(),
      ),
    );
    addTearDown(vm.dispose);
    await tester.pumpWidget(
      MaterialApp(home: SettingsWalletsScreen(viewModel: vm)),
    );
    await tester.pumpAndSettle();

    Future<void> enter(String text) async {
      await tester.tap(find.byIcon(LucideIcons.pencil).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), text);
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
    }

    await enter('');
    expect(find.text('Vui lòng nhập số dư.'), findsOneWidget);
    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();

    await enter('2500000');
    expect(vm.state.walletBalances['Tiền mặt'], 2500000);
    expect(find.text('2.500.000 ₫'), findsOneWidget);

    await enter('-300000');
    expect(vm.state.walletBalances['Tiền mặt'], -300000);
  });
}
