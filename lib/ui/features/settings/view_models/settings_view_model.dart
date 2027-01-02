import 'package:flutter/material.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/utils/cash_entry_csv.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/domain/repositories/debt_repository.dart';
import 'package:cash_flow/domain/repositories/wallet_transfer_repository.dart';

@immutable
class SettingsState {
  const SettingsState({
    this.entries = const [],
    this.transfers = const [],
    this.debts = const [],
    this.biometricLockEnabled = false,
    this.hideAmountOnLaunch = false,
    this.hideAmountInNotifications = true,
    this.saveLocation = true,
    this.walletAdjustments = const {},
    this.themeMode = ThemeMode.system,
    this.isLoading = false,
  });

  final List<CashEntry> entries;

  /// Moves between the user's wallets, newest first.
  final List<WalletTransfer> transfers;

  /// Loans made and taken; they move wallet balances like transfers do.
  final List<Debt> debts;
  final bool biometricLockEnabled;
  final bool hideAmountOnLaunch;
  final bool hideAmountInNotifications;

  /// Whether new transactions record where they were made.
  final bool saveLocation;

  /// What the user's corrections add to each wallet's transactions. Kept apart
  /// from them so income and expense reports stay true.
  final Map<String, int> walletAdjustments;
  final ThemeMode themeMode;
  final bool isLoading;

  /// Balance per wallet: its transactions, transfers, loans and adjustment.
  Map<String, int> get walletBalances {
    final map = <String, int>{
      'Tiền mặt': 0,
      'Vietcombank': 0,
      'Techcombank': 0,
      'MoMo': 0,
    };
    for (final e in entries) {
      if (e.isPending) continue;
      if (e.type == CashEntryType.transfer) {
        map[e.walletName] = (map[e.walletName] ?? 0) - e.amount;
        final dest = e.toWalletName;
        if (dest != null && dest.isNotEmpty) {
          map[dest] = (map[dest] ?? 0) + e.amount;
        }
      } else {
        map[e.walletName] = (map[e.walletName] ?? 0) + e.signedAmount;
      }
    }
    for (final t in transfers) {
      map[t.fromWallet] = (map[t.fromWallet] ?? 0) - t.amount;
      map[t.toWallet] = (map[t.toWallet] ?? 0) + t.amount;
    }
    for (final debt in debts) {
      debt.applyTo(map);
    }
    for (final MapEntry(:key, :value) in walletAdjustments.entries) {
      map[key] = (map[key] ?? 0) + value;
    }
    return map;
  }

  /// Exports transactions with embedded Base64 photos, transfers, loans and
  /// balance corrections in RFC 4180 CSV format.
  String exportCsv() => CashEntryCsv.export(
    entries,
    transfers: transfers,
    debts: debts,
    adjustments: walletAdjustments,
  );

  SettingsState copyWith({
    List<CashEntry>? entries,
    List<WalletTransfer>? transfers,
    List<Debt>? debts,
    bool? biometricLockEnabled,
    bool? hideAmountOnLaunch,
    bool? hideAmountInNotifications,
    bool? saveLocation,
    Map<String, int>? walletAdjustments,
    ThemeMode? themeMode,
    bool? isLoading,
  }) {
    return SettingsState(
      entries: entries ?? this.entries,
      transfers: transfers ?? this.transfers,
      debts: debts ?? this.debts,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      hideAmountOnLaunch: hideAmountOnLaunch ?? this.hideAmountOnLaunch,
      hideAmountInNotifications:
          hideAmountInNotifications ?? this.hideAmountInNotifications,
      saveLocation: saveLocation ?? this.saveLocation,
      walletAdjustments: walletAdjustments ?? this.walletAdjustments,
      themeMode: themeMode ?? this.themeMode,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  /// Whether last month had confirmed spending and stayed within [budget].
  // shortcut: compares with today's monthly budget, store a per-month limit
  // when budgets become historical.
  bool keptBudgetLastMonth(int budget, {required DateTime now}) {
    if (budget <= 0) return false;
    final lastMonth = DateTime(now.year, now.month - 1);
    final spent = entries
        .where((e) {
          final date = e.occurredAt.toLocal();
          return !e.isPending &&
              e.type == CashEntryType.expense &&
              date.year == lastMonth.year &&
              date.month == lastMonth.month;
        })
        .fold(0, (sum, e) => sum + e.amount);
    return spent > 0 && spent <= budget;
  }
}

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({
    required this._repository,
    this._settingsStorage,
    this._transferRepository,
    this._debtRepository,
    this._categoryTagRepository,
  }) {
    _transferRepository?.addListener(_refreshTransfers);
    _debtRepository?.addListener(_refreshDebts);
  }

  final CashEntryRepository _repository;
  CashEntryRepository get repository => _repository;
  final AppSettingsStorage? _settingsStorage;
  final WalletTransferRepository? _transferRepository;
  final DebtRepository? _debtRepository;
  final CategoryTagRepository? _categoryTagRepository;

  SettingsState _state = const SettingsState();
  SettingsState get state => _state;

  Future<void> load() async {
    _emit(_state.copyWith(isLoading: true));
    final prefs = await _settingsStorage?.load();
    if (prefs != null) {
      _state = _state.copyWith(
        saveLocation: prefs.saveLocation,
        walletAdjustments: prefs.walletAdjustments,
      );
    }
    _saveLocationKnown = true;
    await _refreshTransfers();
    await _refreshDebts();
    final res = await _repository.fetchEntries();
    res.when(
      ok: (entries) => _emit(
        _state.copyWith(
          entries: entries,
          biometricLockEnabled:
              prefs?.biometricLockEnabled ?? _state.biometricLockEnabled,
          hideAmountOnLaunch:
              prefs?.hideAmountOnLaunch ?? _state.hideAmountOnLaunch,
          hideAmountInNotifications:
              prefs?.hideAmountInNotifications ??
              _state.hideAmountInNotifications,
          themeMode: prefs?.themeMode ?? _state.themeMode,
          isLoading: false,
        ),
      ),
      err: (_) => _emit(_state.copyWith(isLoading: false)),
    );
  }

  Future<void> refreshEntries() async {
    final result = await _repository.fetchEntries();
    result.when(
      ok: (entries) {
        if (!identical(entries, _state.entries)) {
          _emit(_state.copyWith(entries: entries));
        }
      },
      err: (_) {},
    );
  }

  /// True once per calendar month, when last month ended within [budget].
  /// Needs persisted settings, so it stays quiet without a storage.
  Future<bool> claimBudgetCelebration(int budget, {DateTime? now}) async {
    final storage = _settingsStorage;
    final today = now ?? DateTime.now();
    if (storage == null || !_state.keptBudgetLastMonth(budget, now: today)) {
      return false;
    }
    final month = '${today.year}-${today.month}';
    if (await storage.loadValue(_celebratedMonthKey) == month) return false;
    await storage.save(_celebratedMonthKey, month);
    return true;
  }

  static const _celebratedMonthKey = 'celebratedMonth';

  Future<int> clearAllTransactions() async {
    final result = await _repository.fetchEntries();
    final entries = result.when(
      ok: (list) => List.of(list),
      err: (_) => const <CashEntry>[],
    );
    var deleted = 0;
    for (final entry in entries) {
      final res = await _repository.deleteEntry(entry.id);
      res.when(ok: (_) => deleted++, err: (_) {});
    }
    await _saveAdjustments(const {});
    await _transferRepository?.deleteAllTransfers();
    await _refreshTransfers();
    // Who owes whom is still true; only the balances start over.
    await _debtRepository?.detachWallets();
    await _refreshDebts();
    await refreshEntries();
    return deleted;
  }

  /// Imports a CSV exported by [SettingsState.exportCsv], restoring embedded
  /// Base64 photos into [photoOutputDir] and skipping what is already stored.
  /// Reports `(current, total)` via [onProgress].
  Future<({int imported, int skipped})> importCsv(
    String csvContent, {
    String? photoOutputDir,
    void Function(int current, int total)? onProgress,
  }) async {
    final parsed = CashEntryCsv.parse(
      csvContent,
      photoOutputDir: photoOutputDir,
    );
    final existingRes = await _repository.fetchEntries();
    final existingIds = existingRes.when(
      ok: (list) => list.map((e) => e.id).toSet(),
      err: (_) => _state.entries.map((e) => e.id).toSet(),
    );
    await _refreshTransfers();
    await _refreshDebts();
    final transferIds = {for (final t in _state.transfers) t.id};
    final remaining = {for (final d in _state.debts) d.id: d.remaining};
    final paymentIds = {
      for (final d in _state.debts)
        for (final p in d.payments) p.id,
    };
    // Clearing the transactions keeps the loans but cuts them from wallets;
    // a restore right after that has to tie them again.
    // shortcut: an empty ledger stands in for a reset, track detached links if
    // imports must distinguish a reset from a ledger with only loans.
    final relink =
        existingIds.isEmpty &&
        transferIds.isEmpty &&
        _state.walletAdjustments.isEmpty;

    Future<bool> restoreWallet(
      String debtId,
      String? wallet, {
      String? paymentId,
    }) async {
      if (!relink || wallet == null) return false;
      final result = await _debtRepository?.restoreWalletLink(
        debtId,
        wallet,
        paymentId: paymentId,
      );
      return result?.when(ok: (updated) => updated, err: (_) => false) ?? false;
    }

    Future<bool> addDebt(Debt debt) async {
      if (remaining.containsKey(debt.id)) {
        return restoreWallet(debt.id, debt.walletName);
      }
      final result = await _debtRepository?.saveDebt(debt);
      if (result == null || result.isErr) return false;
      remaining[debt.id] = debt.amount;
      return true;
    }

    Future<bool> addPayment(String debtId, DebtPayment payment) async {
      if (paymentIds.contains(payment.id)) {
        return restoreWallet(debtId, payment.walletName, paymentId: payment.id);
      }
      final left = remaining[debtId];
      if (left == null || payment.amount > left) return false;
      final result = await _debtRepository?.addPayment(debtId, payment);
      if (result == null || result.isErr) return false;
      paymentIds.add(payment.id);
      remaining[debtId] = left - payment.amount;
      return true;
    }

    final steps = <Future<bool> Function()>[
      for (final entry in parsed.entries)
        () async =>
            existingIds.add(entry.id) &&
            (await _repository.addEntry(entry)).isOk,
      for (final transfer in parsed.transfers)
        () async =>
            transferIds.add(transfer.id) &&
            (await _transferRepository?.addTransfer(transfer) ?? _noStorage)
                .isOk,
      for (final debt in parsed.debts) () => addDebt(debt),
      for (final (:debtId, :payment) in parsed.payments)
        () => addPayment(debtId, payment),
      for (final MapEntry(key: wallet, value: amount)
          in parsed.adjustments.entries)
        () async =>
            !_state.walletAdjustments.containsKey(wallet) &&
            (await _saveAdjustments({
              ..._state.walletAdjustments,
              wallet: amount,
            })).isOk,
    ];
    if (steps.isEmpty) return (imported: 0, skipped: 0);

    var imported = 0;
    final total = steps.length;
    onProgress?.call(0, total);
    for (final (i, step) in steps.indexed) {
      if (await step()) imported++;
      onProgress?.call(i + 1, total);
      if (i % 5 == 4) {
        await Future<void>.delayed(Duration.zero);
      }
    }
    if (imported > 0) {
      await _refreshTransfers();
      await _refreshDebts();
    }
    if (imported > 0 || _categoryTagRepository != null) {
      await refreshEntries();
    }
    await _restoreMissingWallets(parsed);
    return (imported: imported, skipped: total - imported);
  }

  Future<void> _restoreMissingWallets(BackupData backup) async {
    final repository = _categoryTagRepository;
    if (repository == null) return;
    final entryIds = {for (final entry in backup.entries) entry.id};
    final transferIds = {for (final transfer in backup.transfers) transfer.id};
    final debtIds = {for (final debt in backup.debts) debt.id};
    final paymentIds = {
      for (final (:debtId, :payment) in backup.payments) (debtId, payment.id),
    };
    // Use the stored records so skipped rows cannot create wallets of their own.
    final names = {
      for (final entry in _state.entries)
        if (entryIds.contains(entry.id)) entry.walletName,
      for (final transfer in _state.transfers)
        if (transferIds.contains(transfer.id)) ...[
          transfer.fromWallet,
          transfer.toWallet,
        ],
      for (final debt in _state.debts) ...[
        if (debtIds.contains(debt.id)) ?debt.walletName,
        for (final payment in debt.payments)
          if (paymentIds.contains((debt.id, payment.id))) ?payment.walletName,
      ],
      for (final wallet in backup.adjustments.keys)
        if (_state.walletAdjustments.containsKey(wallet)) wallet,
    };
    if (names.isEmpty) return;
    final result = await repository.fetchWallets();
    if (result case Ok(value: final wallets)) {
      names.removeAll(wallets.map((wallet) => wallet.name));
      final timestamp = DateTime.now().microsecondsSinceEpoch;
      for (final (index, name) in names.indexed) {
        await repository.addWallet(
          WalletItem(
            id: 'wallet-csv-$timestamp-$index',
            name: name,
            iconKey: 'creditCard',
            colorValue: AppColors.walletColor(name).toARGB32(),
          ),
        );
      }
    }
  }

  static final Result<void, Exception> _noStorage = Err(
    Exception('No transfer storage'),
  );

  Future<void> _refreshTransfers() async {
    final result = await _transferRepository?.fetchTransfers();
    result?.when(
      ok: (transfers) => _emit(_state.copyWith(transfers: transfers)),
      err: (_) {},
    );
  }

  Future<void> _refreshDebts() async {
    final result = await _debtRepository?.fetchDebts();
    result?.when(
      ok: (debts) => _emit(_state.copyWith(debts: debts)),
      err: (_) {},
    );
  }

  Future<Result<void, Exception>> addTransfer(WalletTransfer transfer) =>
      _changeTransfers((repository) => repository.addTransfer(transfer));

  Future<Result<void, Exception>> deleteTransfer(String id) =>
      _changeTransfers((repository) => repository.deleteTransfer(id));

  Future<Result<void, Exception>> _changeTransfers(
    Future<Result<void, Exception>> Function(WalletTransferRepository) change,
  ) async {
    final repository = _transferRepository;
    if (repository == null) return _noStorage;
    final result = await change(repository);
    if (result.isOk) await _refreshTransfers();
    return result;
  }

  /// Makes [walletName] read [balance] from now on; later transactions keep
  /// adding to and taking from it.
  Future<Result<void, Exception>> setWalletBalance(
    String walletName,
    int balance,
  ) async {
    await refreshEntries();
    final current = _state.walletBalances[walletName] ?? 0;
    final previous = _state.walletAdjustments[walletName] ?? 0;
    return _saveAdjustments({
      ..._state.walletAdjustments,
      walletName: previous + balance - current,
    });
  }

  Future<Result<void, Exception>> _saveAdjustments(
    Map<String, int> adjustments,
  ) async {
    try {
      await _settingsStorage?.saveWalletAdjustments(adjustments);
    } on Exception catch (error) {
      return Err(error);
    }
    _emit(_state.copyWith(walletAdjustments: adjustments));
    return const Ok(null);
  }

  void toggleBiometric(bool value) {
    _emit(_state.copyWith(biometricLockEnabled: value));
    _settingsStorage?.save('biometricLockEnabled', value.toString());
  }

  void toggleHideOnLaunch(bool value) {
    _emit(_state.copyWith(hideAmountOnLaunch: value));
    _settingsStorage?.save('hideAmountOnLaunch', value.toString());
  }

  void toggleHideInNotifications(bool value) {
    _emit(_state.copyWith(hideAmountInNotifications: value));
    _settingsStorage?.save('hideAmountInNotifications', value.toString());
  }

  void toggleSaveLocation(bool value) {
    _saveLocationKnown = true;
    _emit(_state.copyWith(saveLocation: value));
    _settingsStorage?.save('saveLocation', value.toString());
  }

  bool _saveLocationKnown = false;

  /// The stored choice, also right after launch when [load] has not finished:
  /// a bank notification or a home widget can record a transaction that early.
  Future<bool> shouldSaveLocation() async {
    final storage = _settingsStorage;
    if (_saveLocationKnown || storage == null) return _state.saveLocation;
    return await storage.loadValue('saveLocation') != 'false';
  }

  void setThemeMode(ThemeMode mode) {
    _emit(_state.copyWith(themeMode: mode));
    _settingsStorage?.save('themeMode', mode.name);
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _transferRepository?.removeListener(_refreshTransfers);
    _debtRepository?.removeListener(_refreshDebts);
    super.dispose();
  }

  void _emit(SettingsState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }
}
