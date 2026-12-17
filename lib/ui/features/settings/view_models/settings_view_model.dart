import 'package:flutter/material.dart';
import 'package:cash_flow/core/utils/cash_entry_csv.dart';
import 'package:cash_flow/data/services/app_settings_storage.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';

@immutable
class SettingsState {
  const SettingsState({
    this.entries = const [],
    this.biometricLockEnabled = false,
    this.hideAmountOnLaunch = false,
    this.hideAmountInNotifications = true,
    this.themeMode = ThemeMode.system,
    this.isLoading = false,
  });

  final List<CashEntry> entries;
  final bool biometricLockEnabled;
  final bool hideAmountOnLaunch;
  final bool hideAmountInNotifications;
  final ThemeMode themeMode;
  final bool isLoading;

  /// Computes net balance per wallet from all recorded transactions.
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
    return map;
  }

  /// Exports all transactions in RFC 4180 CSV format with embedded Base64 photos.
  String exportCsv() => CashEntryCsv.export(entries);

  SettingsState copyWith({
    List<CashEntry>? entries,
    bool? biometricLockEnabled,
    bool? hideAmountOnLaunch,
    bool? hideAmountInNotifications,
    ThemeMode? themeMode,
    bool? isLoading,
  }) {
    return SettingsState(
      entries: entries ?? this.entries,
      biometricLockEnabled: biometricLockEnabled ?? this.biometricLockEnabled,
      hideAmountOnLaunch: hideAmountOnLaunch ?? this.hideAmountOnLaunch,
      hideAmountInNotifications:
          hideAmountInNotifications ?? this.hideAmountInNotifications,
      themeMode: themeMode ?? this.themeMode,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({required this._repository, this._settingsStorage});

  final CashEntryRepository _repository;
  CashEntryRepository get repository => _repository;
  final AppSettingsStorage? _settingsStorage;

  SettingsState _state = const SettingsState();
  SettingsState get state => _state;

  Future<void> load() async {
    _emit(_state.copyWith(isLoading: true));
    final prefs = await _settingsStorage?.load();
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
    await refreshEntries();
    return deleted;
  }

  /// Imports transactions from a CSV exported by [SettingsState.exportCsv],
  /// restoring embedded Base64 photos into [photoOutputDir] and skipping
  /// existing entry IDs. Reports `(current, total)` via [onProgress].
  Future<({int imported, int skipped})> importCsv(
    String csvContent, {
    String? photoOutputDir,
    void Function(int current, int total)? onProgress,
  }) async {
    final parsed = CashEntryCsv.parse(
      csvContent,
      photoOutputDir: photoOutputDir,
    );
    if (parsed.isEmpty) return (imported: 0, skipped: 0);

    final existingRes = await _repository.fetchEntries();
    final existingIds = existingRes.when(
      ok: (list) => list.map((e) => e.id).toSet(),
      err: (_) => _state.entries.map((e) => e.id).toSet(),
    );

    var imported = 0;
    var skipped = 0;
    final total = parsed.length;
    onProgress?.call(0, total);
    for (var i = 0; i < total; i++) {
      final entry = parsed[i];
      if (existingIds.contains(entry.id)) {
        skipped++;
      } else {
        final addRes = await _repository.addEntry(entry);
        addRes.when(
          ok: (_) {
            existingIds.add(entry.id);
            imported++;
          },
          err: (_) => skipped++,
        );
      }
      onProgress?.call(i + 1, total);
      if (i % 5 == 4) {
        await Future<void>.delayed(Duration.zero);
      }
    }
    if (imported > 0) {
      await refreshEntries();
    }
    return (imported: imported, skipped: skipped);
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

  void setThemeMode(ThemeMode mode) {
    _emit(_state.copyWith(themeMode: mode));
    _settingsStorage?.save('themeMode', mode.name);
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _emit(SettingsState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }
}
