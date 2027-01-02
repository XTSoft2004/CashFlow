import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/domain/repositories/debt_repository.dart';

class InMemoryDebtRepository extends ChangeNotifier implements DebtRepository {
  final Map<String, Debt> _debts = {};
  final Map<String, List<DebtPayment>> _payments = {};

  static Debt _build(Debt d, List<DebtPayment> payments, {bool keep = true}) =>
      Debt(
        id: d.id,
        person: d.person,
        direction: d.direction,
        amount: d.amount,
        startedAt: d.startedAt,
        dueDate: d.dueDate,
        walletName: keep ? d.walletName : null,
        note: d.note,
        payments: List.of(payments)
          ..sort((a, b) => b.paidAt.compareTo(a.paidAt)),
      );

  Result<void, Exception> _changed() {
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<List<Debt>, Exception>> fetchDebts() async => Ok(
    [for (final d in _debts.values) _build(d, _payments[d.id] ?? const [])]
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt)),
  );

  @override
  Future<Result<void, Exception>> saveDebt(Debt debt) async {
    _debts[debt.id] = debt;
    return _changed();
  }

  @override
  Future<Result<void, Exception>> deleteDebt(String id) async {
    _debts.remove(id);
    _payments.remove(id);
    return _changed();
  }

  @override
  Future<Result<void, Exception>> addPayment(
    String debtId,
    DebtPayment payment,
  ) async {
    _payments.putIfAbsent(debtId, () => []).add(payment);
    return _changed();
  }

  @override
  Future<Result<void, Exception>> deletePayment(String id) async {
    for (final list in _payments.values) {
      list.removeWhere((p) => p.id == id);
    }
    return _changed();
  }

  @override
  Future<Result<bool, Exception>> restoreWalletLink(
    String debtId,
    String walletName, {
    String? paymentId,
  }) async {
    final debt = _debts[debtId];
    if (debt == null) return const Ok(false);
    if (paymentId == null) {
      if (debt.walletName != null) return const Ok(false);
      _debts[debtId] = debt.withWallet(walletName);
    } else {
      final payments = _payments[debtId];
      if (payments == null) return const Ok(false);
      final index = payments.indexWhere((payment) => payment.id == paymentId);
      if (index < 0 || payments[index].walletName != null) {
        return const Ok(false);
      }
      final payment = payments[index];
      payments[index] = DebtPayment(
        id: payment.id,
        amount: payment.amount,
        paidAt: payment.paidAt,
        walletName: walletName,
      );
    }
    notifyListeners();
    return const Ok(true);
  }

  @override
  Future<Result<void, Exception>> detachWallets() async {
    _debts.updateAll((_, d) => _build(d, const [], keep: false));
    _payments.updateAll(
      (_, list) => [
        for (final p in list)
          DebtPayment(id: p.id, amount: p.amount, paidAt: p.paidAt),
      ],
    );
    return _changed();
  }
}
