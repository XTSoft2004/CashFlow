import 'package:flutter/material.dart';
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
  SettingsViewModel({required this._repository});

  final CashEntryRepository _repository;

  SettingsState _state = const SettingsState();
  SettingsState get state => _state;

  Future<void> load() async {
    _emit(_state.copyWith(isLoading: true));
    final res = await _repository.fetchEntries();
    res.when(
      ok: (entries) => _emit(_state.copyWith(entries: entries, isLoading: false)),
      err: (_) => _emit(_state.copyWith(isLoading: false)),
    );
  }

  void toggleBiometric(bool value) =>
      _emit(_state.copyWith(biometricLockEnabled: value));

  void toggleHideOnLaunch(bool value) =>
      _emit(_state.copyWith(hideAmountOnLaunch: value));

  void toggleHideInNotifications(bool value) =>
      _emit(_state.copyWith(hideAmountInNotifications: value));

  void setThemeMode(ThemeMode mode) =>
      _emit(_state.copyWith(themeMode: mode));

  void _emit(SettingsState next) {
    _state = next;
    notifyListeners();
  }
}
