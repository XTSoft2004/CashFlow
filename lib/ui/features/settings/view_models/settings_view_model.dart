import 'package:flutter/material.dart';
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
      map[e.walletName] = (map[e.walletName] ?? 0) + e.signedAmount;
    }
    return map;
  }

  /// Exports all transactions in CSV format.
  String exportCsv() {
    final buffer = StringBuffer(
      'id,title,amount,type,category,wallet,occurred_at,location,note\n',
    );
    for (final e in entries) {
      final safeTitle = e.title.replaceAll(',', ' ');
      final safeLoc = (e.locationName ?? '').replaceAll(',', ' ');
      final safeNote = (e.note ?? '').replaceAll(',', ' ');
      buffer.writeln(
        '${e.id},$safeTitle,${e.amount},${e.type.name},${e.category},'
        '${e.walletName},${e.occurredAt.toIso8601String()},$safeLoc,$safeNote',
      );
    }
    return buffer.toString();
  }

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
