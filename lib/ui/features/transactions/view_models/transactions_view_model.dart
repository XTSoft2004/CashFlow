import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/utils/location_clusterer.dart';
import 'package:cash_flow/data/services/learned_category_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';

enum TransactionsViewMode { list, calendar, recurring, map }

@immutable
class TransactionsState {
  TransactionsState({
    this.allEntries = const [],
    this.filter = const TransactionFilter(),
    this.mode = TransactionsViewMode.list,
    DateTime? focusedMonth,
    this.selectedDay,
    this.monthFilterEnabled = false,
    this.clusterRadiusKm = 1.5,
    this.isLoading = false,
    this.errorMessage,
  }) : focusedMonthOverride = focusedMonth;

  final List<CashEntry> allEntries;
  final TransactionFilter filter;
  final TransactionsViewMode mode;
  final DateTime? focusedMonthOverride;
  final DateTime? selectedDay;
  final bool monthFilterEnabled;
  final double clusterRadiusKm;
  final bool isLoading;
  final String? errorMessage;

  DateTime get focusedMonth =>
      focusedMonthOverride ??
      DateTime(DateTime.now().year, DateTime.now().month);

  late final List<CashEntry> filteredEntries = allEntries
      .where((e) {
        if (!filter.matches(e)) return false;
        if (monthFilterEnabled) {
          return e.occurredAt.year == focusedMonth.year &&
              e.occurredAt.month == focusedMonth.month;
        }
        return true;
      })
      .toList(growable: false);

  late final List<CashEntry> monthEntries = allEntries
      .where((e) {
        if (!filter.matches(e)) return false;
        return e.occurredAt.year == focusedMonth.year &&
            e.occurredAt.month == focusedMonth.month;
      })
      .toList(growable: false);

  List<LocationCluster> get clusters =>
      LocationClusterer.cluster(filteredEntries, radiusKm: clusterRadiusKm);

  late final Map<DateTime, List<CashEntry>> groupedByDay = _groupByDay();

  Map<DateTime, List<CashEntry>> _groupByDay() {
    final map = <DateTime, List<CashEntry>>{};
    for (final entry in filteredEntries) {
      final day = DateTime(
        entry.occurredAt.year,
        entry.occurredAt.month,
        entry.occurredAt.day,
      );
      map.putIfAbsent(day, () => []).add(entry);
    }
    final sortedKeys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    return {for (final k in sortedKeys) k: map[k]!};
  }

  List<CashEntry> entriesForDay(DateTime day) {
    return filteredEntries
        .where(
          (e) =>
              e.occurredAt.year == day.year &&
              e.occurredAt.month == day.month &&
              e.occurredAt.day == day.day,
        )
        .toList(growable: false);
  }

  TransactionsState copyWith({
    List<CashEntry>? allEntries,
    TransactionFilter? filter,
    TransactionsViewMode? mode,
    DateTime? focusedMonth,
    DateTime? selectedDay,
    bool clearSelectedDay = false,
    bool? monthFilterEnabled,
    double? clusterRadiusKm,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TransactionsState(
      allEntries: allEntries ?? this.allEntries,
      filter: filter ?? this.filter,
      mode: mode ?? this.mode,
      focusedMonth: focusedMonth ?? focusedMonthOverride,
      selectedDay: clearSelectedDay ? null : (selectedDay ?? this.selectedDay),
      monthFilterEnabled: monthFilterEnabled ?? this.monthFilterEnabled,
      clusterRadiusKm: clusterRadiusKm ?? this.clusterRadiusKm,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class TransactionsViewModel extends ChangeNotifier {
  TransactionsViewModel({
    required this._repository,
    this.learnedCategoryService,
  });

  final CashEntryRepository _repository;
  final LearnedCategoryService? learnedCategoryService;

  TransactionsState _state = TransactionsState(selectedDay: DateTime.now());
  TransactionsState get state => _state;

  Future<void> load() async {
    if (_state.allEntries.isEmpty) {
      _emit(_state.copyWith(isLoading: true, clearError: true));
    }
    final result = await _repository.fetchEntries();
    result.when(
      ok: (entries) {
        if (!identical(_state.allEntries, entries) || _state.isLoading) {
          _emit(
            _state.copyWith(
              allEntries: entries,
              isLoading: false,
              clearError: true,
            ),
          );
        }
      },
      err: (err) => _emit(
        _state.copyWith(isLoading: false, errorMessage: err.toString()),
      ),
    );
  }

  Future<void> addEntry(CashEntry entry) async {
    final result = await _repository.addEntry(entry);
    await result.when(
      ok: (_) async {
        await learnedCategoryService?.learn(
          title: entry.title,
          note: entry.note,
          category: entry.category,
        );
        await load();
      },
      err: (err) async => _emit(_state.copyWith(errorMessage: err.toString())),
    );
  }

  Future<void> updateEntry(CashEntry entry) async {
    final result = await _repository.updateEntry(entry);
    await result.when(
      ok: (_) async {
        await learnedCategoryService?.learn(
          title: entry.title,
          note: entry.note,
          category: entry.category,
        );
        await load();
      },
      err: (err) async => _emit(_state.copyWith(errorMessage: err.toString())),
    );
  }

  Future<void> deleteEntry(String id) async {
    _emit(
      _state.copyWith(
        allEntries: _state.allEntries
            .where((e) => e.id != id)
            .toList(growable: false),
      ),
    );
    final result = await _repository.deleteEntry(id);
    await result.when(
      ok: (_) => load(),
      err: (err) async {
        _emit(_state.copyWith(errorMessage: err.toString()));
        await load();
      },
    );
  }

  void setMode(TransactionsViewMode mode) => _emit(_state.copyWith(mode: mode));

  void updateFilter(TransactionFilter filter) =>
      _emit(_state.copyWith(filter: filter));

  void resetFilter() =>
      _emit(_state.copyWith(filter: const TransactionFilter()));

  void selectDay(DateTime? day) => _emit(
    day == null
        ? _state.copyWith(clearSelectedDay: true)
        : _state.copyWith(selectedDay: day),
  );

  void changeMonth(int deltaMonths) {
    final current = _state.focusedMonth;
    final next = DateTime(current.year, current.month + deltaMonths);
    _emit(
      _state.copyWith(
        focusedMonth: next,
        clearSelectedDay: true,
        monthFilterEnabled: true,
      ),
    );
  }

  void setFocusedMonth(DateTime month, {bool filterByMonth = true}) {
    _emit(
      _state.copyWith(
        focusedMonth: DateTime(month.year, month.month),
        clearSelectedDay: true,
        monthFilterEnabled: filterByMonth,
      ),
    );
  }

  void clearMonthFilter() => _emit(_state.copyWith(monthFilterEnabled: false));

  void setClusterRadius(double radiusKm) =>
      _emit(_state.copyWith(clusterRadiusKm: radiusKm));

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _emit(TransactionsState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }
}
