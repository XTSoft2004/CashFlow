import 'package:flutter/foundation.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';

/// Immutable UI snapshot exposed by [DashboardViewModel].
@immutable
class DashboardState {
  const DashboardState({
    this.entries = const [],
    this.isLoading = false,
    this.isAmountHidden = false,
    this.errorMessage,
  });

  final List<CashEntry> entries;
  final bool isLoading;
  final bool isAmountHidden;
  final String? errorMessage;

  int get totalIncome => entries
      .where((e) => e.type == CashEntryType.income)
      .fold(0, (sum, e) => sum + e.amount);

  int get totalExpense => entries
      .where((e) => e.type == CashEntryType.expense)
      .fold(0, (sum, e) => sum + e.amount);

  int get netBalance => totalIncome - totalExpense;

  DashboardState copyWith({
    List<CashEntry>? entries,
    bool? isLoading,
    bool? isAmountHidden,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DashboardState(
      entries: entries ?? this.entries,
      isLoading: isLoading ?? this.isLoading,
      isAmountHidden: isAmountHidden ?? this.isAmountHidden,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// ViewModel managing dashboard state via explicit immutable snapshots.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({required this._repository});

  final CashEntryRepository _repository;

  DashboardState _state = const DashboardState();
  DashboardState get state => _state;

  Future<void> load() async {
    _emit(_state.copyWith(isLoading: true, clearError: true));
    final result = await _repository.fetchEntries();
    result.when(
      ok: (entries) => _emit(_state.copyWith(entries: entries, isLoading: false)),
      err: (error) => _emit(
        _state.copyWith(isLoading: false, errorMessage: error.toString()),
      ),
    );
  }

  Future<void> addEntry(CashEntry entry) async {
    final result = await _repository.addEntry(entry);
    await result.when(
      ok: (_) => load(),
      err: (error) async {
        _emit(_state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  Future<void> updateEntry(CashEntry entry) async {
    final result = await _repository.updateEntry(entry);
    await result.when(
      ok: (_) => load(),
      err: (error) async {
        _emit(_state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  Future<void> addQuickSample() async {
    final now = DateTime.now();
    final entry = CashEntry(
      id: 'entry-${now.microsecondsSinceEpoch}',
      title: 'Coffee',
      amount: 55000,
      type: CashEntryType.expense,
      category: 'Food',
      occurredAt: now,
    );
    final result = await _repository.addEntry(entry);
    await result.when(
      ok: (_) => load(),
      err: (error) async {
        _emit(_state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  Future<void> deleteEntry(String id) async {
    final result = await _repository.deleteEntry(id);
    await result.when(
      ok: (_) => load(),
      err: (error) async {
        _emit(_state.copyWith(errorMessage: error.toString()));
      },
    );
  }

  void toggleAmountVisibility() {
    _emit(_state.copyWith(isAmountHidden: !_state.isAmountHidden));
  }

  void _emit(DashboardState next) {
    _state = next;
    notifyListeners();
  }
}
