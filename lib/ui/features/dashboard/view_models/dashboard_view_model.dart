import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/utils/reverse_geocoder.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';

/// Immutable UI snapshot exposed by [DashboardViewModel].
@immutable
class DashboardState {
  DashboardState({
    this.entries = const [],
    this.isLoading = false,
    this.isAmountHidden = false,
    this.errorMessage,
    this.monthlyBudget = 0,
    this._referenceDate,
  });

  final List<CashEntry> entries;
  final bool isLoading;
  final bool isAmountHidden;
  final String? errorMessage;
  final int monthlyBudget;
  final DateTime? _referenceDate;

  late final _totals = _calculateTotals();

  int get totalIncome => _totals.income;
  int get totalExpense => _totals.expense;
  int get monthIncome => _totals.monthIncome;
  int get monthExpense => _totals.monthExpense;

  ({int income, int expense, int monthIncome, int monthExpense})
  _calculateTotals() {
    final now = _referenceDate ?? DateTime.now();
    var income = 0;
    var expense = 0;
    var monthIncome = 0;
    var monthExpense = 0;
    for (final entry in entries) {
      if (entry.isPending) continue;
      final date = entry.occurredAt.toLocal();
      final inMonth = date.year == now.year && date.month == now.month;
      if (entry.type == CashEntryType.income) {
        income += entry.amount;
        if (inMonth) monthIncome += entry.amount;
      } else if (entry.type == CashEntryType.expense) {
        expense += entry.amount;
        if (inMonth) monthExpense += entry.amount;
      }
    }
    return (
      income: income,
      expense: expense,
      monthIncome: monthIncome,
      monthExpense: monthExpense,
    );
  }

  int get netBalance => totalIncome - totalExpense;

  DashboardState copyWith({
    List<CashEntry>? entries,
    bool? isLoading,
    bool? isAmountHidden,
    String? errorMessage,
    bool clearError = false,
    int? monthlyBudget,
  }) {
    return DashboardState(
      entries: entries ?? this.entries,
      isLoading: isLoading ?? this.isLoading,
      isAmountHidden: isAmountHidden ?? this.isAmountHidden,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      monthlyBudget: monthlyBudget ?? this.monthlyBudget,
      referenceDate: _referenceDate,
    );
  }
}

/// ViewModel managing dashboard state via explicit immutable snapshots.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required this._repository,
    this._budgetRepository,
    bool hideUntilSettingsLoad = false,
  }) : _state = DashboardState(isAmountHidden: hideUntilSettingsLoad);

  final CashEntryRepository _repository;
  final BudgetRepository? _budgetRepository;

  DashboardState _state;
  DashboardState get state => _state;

  Future<void> load() async {
    if (_state.entries.isEmpty) {
      _emit(_state.copyWith(isLoading: true, clearError: true));
    }
    final result = await _repository.fetchEntries();
    result.when(
      ok: (entries) {
        if (identical(entries, _state.entries) && !_state.isLoading) return;
        _emit(
          _state.copyWith(entries: entries, isLoading: false, clearError: true),
        );
        unawaited(
          ReverseGeocoder.backfillMissingAddresses(entries, (updated) async {
            if (_disposed) return;
            final current = (await _repository.fetchEntries()).when(
              ok: (items) =>
                  items.where((entry) => entry.id == updated.id).firstOrNull,
              err: (_) => null,
            );
            if (current == null ||
                current.latitude != updated.latitude ||
                current.longitude != updated.longitude) {
              return;
            }
            final location = current.locationName?.trim() ?? '';
            if (location.isNotEmpty && location != 'Vị trí hiện tại') return;
            final saved = await _repository.updateEntry(
              current.copyWith(locationName: updated.locationName),
            );
            if (saved.isErr) return;
            final refreshed = await _repository.fetchEntries();
            refreshed.when(
              ok: (list) => _emit(_state.copyWith(entries: list)),
              err: (_) {},
            );
          }),
        );
      },
      err: (error) => _emit(
        _state.copyWith(isLoading: false, errorMessage: error.toString()),
      ),
    );
  }

  Future<void> refreshBudget() async {
    final result = await _budgetRepository?.fetchBudgets();
    result?.when(
      ok: (items) {
        final monthlyBudget =
            items
                .where((item) => item.category == null)
                .firstOrNull
                ?.limitAmount ??
            0;
        if (monthlyBudget != _state.monthlyBudget) {
          _emit(_state.copyWith(monthlyBudget: monthlyBudget));
        }
      },
      err: (_) {},
    );
  }

  void applyLaunchPrivacy(bool hidden) {
    if (hidden != _state.isAmountHidden) {
      _emit(_state.copyWith(isAmountHidden: hidden));
    }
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
    _emit(
      _state.copyWith(
        entries: _state.entries
            .where((e) => e.id != id)
            .toList(growable: false),
      ),
    );
    final result = await _repository.deleteEntry(id);
    await result.when(
      ok: (_) => load(),
      err: (error) async {
        _emit(_state.copyWith(errorMessage: error.toString()));
        await load();
      },
    );
  }

  void toggleAmountVisibility() {
    _emit(_state.copyWith(isAmountHidden: !_state.isAmountHidden));
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _emit(DashboardState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }
}
