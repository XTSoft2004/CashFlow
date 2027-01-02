import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/utils/debt_reminders.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/repositories/debt_repository.dart';

@immutable
class DebtState {
  DebtState({
    this.debts = const [],
    this.isLoading = true,
    this.failed = false,
    this.notificationsAllowed = true,
  });

  final List<Debt> debts;
  final bool isLoading;
  final bool failed;

  /// False when Android would drop the due-date reminders.
  final bool notificationsAllowed;

  /// Unpaid loans, the most pressing due date first and undated ones last.
  late final List<Debt> open = debts.where((d) => !d.isSettled).toList()
    ..sort((a, b) {
      final (x, y) = (a.dueDate, b.dueDate);
      if (x == null && y == null) return b.startedAt.compareTo(a.startedAt);
      if (x == null) return 1;
      if (y == null) return -1;
      return x.compareTo(y);
    });

  late final List<Debt> settled = debts.where((d) => d.isSettled).toList();

  int outstanding(DebtDirection direction) => open
      .where((d) => d.direction == direction)
      .fold(0, (sum, d) => sum + d.remaining);

  /// Names already in the book, latest first, to save typing.
  List<String> get people => {for (final d in debts) d.person}.toList();

  Debt? byId(String id) => debts.where((d) => d.id == id).firstOrNull;

  DebtState copyWith({
    List<Debt>? debts,
    bool? isLoading,
    bool? failed,
    bool? notificationsAllowed,
  }) => DebtState(
    debts: debts ?? this.debts,
    isLoading: isLoading ?? this.isLoading,
    failed: failed ?? this.failed,
    notificationsAllowed: notificationsAllowed ?? this.notificationsAllowed,
  );
}

class DebtViewModel extends ChangeNotifier {
  DebtViewModel({
    required this._repository,
    BankNotificationBridge? bridge,
    bool Function()? hideAmounts,
  }) : _bridge = bridge ?? BankNotificationBridge(),
       _hideAmounts = hideAmounts ?? (() => true) {
    _repository.addListener(load);
  }

  final DebtRepository _repository;
  final BankNotificationBridge _bridge;
  final bool Function() _hideAmounts;

  DebtState _state = DebtState();
  DebtState get state => _state;

  Future<void> load() async {
    final result = await _repository.fetchDebts();
    result.when(
      ok: (debts) => _emit(
        _state.copyWith(debts: debts, isLoading: false, failed: false),
      ),
      err: (_) => _emit(_state.copyWith(isLoading: false, failed: true)),
    );
    // Saving must not wait for Android.
    unawaited(syncReminders());
  }

  bool _syncedHideAmounts = true;

  /// Hands Android the reminders still to come, replacing the earlier set.
  Future<void> syncReminders() async {
    // Unread loans must not wipe reminders that are already set.
    if (_disposed || _state.isLoading || _state.failed) return;
    final hide = _syncedHideAmounts = _hideAmounts();
    await _bridge.scheduleDebtReminders(
      debtReminders(_state.debts, now: DateTime.now(), hideAmounts: hide),
    );
  }

  /// Rewrites the reminders when the "hide amounts" setting has changed.
  void onSettingsChanged() {
    if (_hideAmounts() != _syncedHideAmounts) syncReminders();
  }

  Future<void> checkNotifications() async {
    final allowed = await _bridge.isPostNotificationGranted();
    _emit(_state.copyWith(notificationsAllowed: allowed));
  }

  /// Asks once in a system dialog; after a refusal, opens the app's settings.
  Future<void> allowNotifications({bool openSettings = false}) async {
    if (await _bridge.isPostNotificationGranted()) return checkNotifications();
    await _bridge.requestPostNotificationPermission();
    await checkNotifications();
    if (openSettings && !_state.notificationsAllowed) {
      await _bridge.openAppSettings();
    }
  }

  Future<Result<void, Exception>> saveDebt(Debt debt) =>
      _change(() => _repository.saveDebt(debt));

  Future<Result<void, Exception>> deleteDebt(String id) =>
      _change(() => _repository.deleteDebt(id));

  Future<Result<void, Exception>> addPayment(
    String debtId,
    DebtPayment payment,
  ) async {
    final debt = _state.byId(debtId);
    if (debt == null || payment.amount > debt.remaining) {
      return Err(Exception('Payment exceeds what is left'));
    }
    return _change(() => _repository.addPayment(debtId, payment));
  }

  Future<Result<void, Exception>> deletePayment(String id) =>
      _change(() => _repository.deletePayment(id));

  Future<Result<void, Exception>> _change(
    Future<Result<void, Exception>> Function() change,
  ) async {
    final result = await change();
    if (result.isOk) await load();
    return result;
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _repository.removeListener(load);
    super.dispose();
  }

  void _emit(DebtState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }
}
