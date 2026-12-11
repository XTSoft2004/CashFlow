import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DashboardViewModel loads seed entries and computes totals', () async {
    final repo = InMemoryCashEntryRepository(
      storage: LocalCashStorageService(),
    );
    final vm = DashboardViewModel(repository: repo);
    addTearDown(vm.dispose);

    await vm.load();

    expect(vm.state.isLoading, isFalse);
    expect(vm.state.errorMessage, isNull);
    expect(vm.state.entries, hasLength(3));
    expect(vm.state.totalIncome, 25000000);
    expect(vm.state.totalExpense, 8750000);
    expect(vm.state.netBalance, 16250000);
  });

  test('DashboardViewModel adds and deletes entry', () async {
    final repo = InMemoryCashEntryRepository(
      storage: LocalCashStorageService(seed: const []),
    );
    final vm = DashboardViewModel(repository: repo);
    addTearDown(vm.dispose);

    await vm.addQuickSample();
    expect(vm.state.entries, hasLength(1));
    expect(vm.state.totalExpense, 55000);

    final id = vm.state.entries.first.id;
    await vm.deleteEntry(id);
    expect(vm.state.entries, isEmpty);
  });
}
