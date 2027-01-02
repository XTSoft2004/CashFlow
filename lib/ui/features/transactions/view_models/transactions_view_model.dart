import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/utils/location_clusterer.dart';
import 'package:cash_flow/data/services/learned_category_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';
import 'package:cash_flow/domain/repositories/debt_repository.dart';
import 'package:cash_flow/domain/repositories/wallet_transfer_repository.dart';

enum TransactionsViewMode { list, calendar, recurring, map }

/// One line of the ledger: exactly one of the three is set.
typedef LedgerItem = ({
  CashEntry? entry,
  WalletTransfer? transfer,
  DebtMove? debt,
});

/// Interleaves lists that are each newest first.
List<LedgerItem> mergeLedger(
  List<CashEntry> entries,
  List<WalletTransfer> transfers, [
  List<DebtMove> debts = const [],
]) {
  final items = <LedgerItem>[];
  var nextTransfer = 0;
  var nextDebt = 0;

  // Everything newer than [limit]; all that is left when null.
  void addMovesAfter(DateTime? limit) {
    while (true) {
      final transfer = transfers.elementAtOrNull(nextTransfer);
      final debt = debts.elementAtOrNull(nextDebt);
      final debtFirst =
          debt != null &&
          (transfer == null || debt.occurredAt.isAfter(transfer.occurredAt));
      final at = debtFirst ? debt.occurredAt : transfer?.occurredAt;
      if (at == null || (limit != null && !at.isAfter(limit))) return;
      if (debtFirst) {
        items.add((entry: null, transfer: null, debt: debt));
        nextDebt++;
      } else {
        items.add((entry: null, transfer: transfer, debt: null));
        nextTransfer++;
      }
    }
  }

  for (final entry in entries) {
    addMovesAfter(entry.occurredAt);
    items.add((entry: entry, transfer: null, debt: null));
  }
  addMovesAfter(null);
  return items;
}

@immutable
class TransactionsState {
  TransactionsState({
    this.allEntries = const [],
    this.allTransfers = const [],
    this.allDebtMoves = const [],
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
  final List<WalletTransfer> allTransfers;
  final List<DebtMove> allDebtMoves;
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

  bool _inFocusedMonth(DateTime d) =>
      d.year == focusedMonth.year && d.month == focusedMonth.month;

  late final List<WalletTransfer> filteredTransfers = allTransfers
      .where(
        (t) =>
            filter.matchesTransfer(t) &&
            (!monthFilterEnabled || _inFocusedMonth(t.occurredAt)),
      )
      .toList(growable: false);

  late final List<WalletTransfer> monthTransfers = allTransfers
      .where(
        (t) => filter.matchesTransfer(t) && _inFocusedMonth(t.occurredAt),
      )
      .toList(growable: false);

  late final List<DebtMove> filteredDebtMoves = allDebtMoves
      .where(
        (m) =>
            filter.matchesDebt(m) &&
            (!monthFilterEnabled || _inFocusedMonth(m.occurredAt)),
      )
      .toList(growable: false);

  late final List<DebtMove> monthDebtMoves = allDebtMoves
      .where((m) => filter.matchesDebt(m) && _inFocusedMonth(m.occurredAt))
      .toList(growable: false);

  List<LocationCluster> get clusters =>
      LocationClusterer.cluster(filteredEntries, radiusKm: clusterRadiusKm);

  late final Map<DateTime, List<LedgerItem>> groupedByDay = _groupByDay();

  Map<DateTime, List<LedgerItem>> _groupByDay() {
    final map = <DateTime, List<LedgerItem>>{};
    for (final item in mergeLedger(
      filteredEntries,
      filteredTransfers,
      filteredDebtMoves,
    )) {
      final at =
          item.entry?.occurredAt ??
          item.transfer?.occurredAt ??
          item.debt!.occurredAt;
      final day = DateTime(at.year, at.month, at.day);
      map.putIfAbsent(day, () => []).add(item);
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
    List<WalletTransfer>? allTransfers,
    List<DebtMove>? allDebtMoves,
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
      allTransfers: allTransfers ?? this.allTransfers,
      allDebtMoves: allDebtMoves ?? this.allDebtMoves,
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
    this._transferRepository,
    this._debtRepository,
    this.learnedCategoryService,
  }) {
    _transferRepository?.addListener(_loadTransfers);
    _debtRepository?.addListener(_loadDebts);
  }

  final CashEntryRepository _repository;
  final WalletTransferRepository? _transferRepository;
  final DebtRepository? _debtRepository;
  final LearnedCategoryService? learnedCategoryService;

  TransactionsState _state = TransactionsState(selectedDay: DateTime.now());
  TransactionsState get state => _state;

  Future<void> load() async {
    if (_state.allEntries.isEmpty) {
      _emit(_state.copyWith(isLoading: true, clearError: true));
    }
    await _loadTransfers();
    await _loadDebts();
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

  Future<void> _loadTransfers() async {
    final result = await _transferRepository?.fetchTransfers();
    result?.when(
      ok: (transfers) {
        if (listEquals(_state.allTransfers, transfers)) return;
        _emit(_state.copyWith(allTransfers: transfers));
      },
      err: (err) => _emit(_state.copyWith(errorMessage: err.toString())),
    );
  }

  Future<void> _loadDebts() async {
    final result = await _debtRepository?.fetchDebts();
    result?.when(
      ok: (debts) {
        if (debts.isEmpty && _state.allDebtMoves.isEmpty) return;
        _emit(_state.copyWith(allDebtMoves: DebtMove.listFrom(debts)));
      },
      err: (err) => _emit(_state.copyWith(errorMessage: err.toString())),
    );
  }

  Future<void> deleteTransfer(String id) async {
    // Gone at once: the swiped row may not be built again.
    _emit(
      _state.copyWith(
        allTransfers: _state.allTransfers
            .where((t) => t.id != id)
            .toList(growable: false),
      ),
    );
    final result = await _transferRepository?.deleteTransfer(id);
    if (result != null && result.isErr) await _loadTransfers();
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
    _transferRepository?.removeListener(_loadTransfers);
    _debtRepository?.removeListener(_loadDebts);
    super.dispose();
  }

  void _emit(TransactionsState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }
}
