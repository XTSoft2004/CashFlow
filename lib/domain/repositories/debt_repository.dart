import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/debt.dart';

/// Repository contract for loans and their repayments. Notifies its listeners
/// after every change.
abstract interface class DebtRepository implements Listenable {
  /// Newest first, each with its payments.
  Future<Result<List<Debt>, Exception>> fetchDebts();

  /// Adds the loan or replaces its details; payments are left as they are.
  Future<Result<void, Exception>> saveDebt(Debt debt);

  /// Removes the loan together with its payments.
  Future<Result<void, Exception>> deleteDebt(String id);
  Future<Result<void, Exception>> addPayment(
    String debtId,
    DebtPayment payment,
  );
  Future<Result<void, Exception>> deletePayment(String id);

  /// Restores a missing wallet link on a loan or one of its repayments.
  /// Returns false when the record is missing or already linked to a wallet.
  Future<Result<bool, Exception>> restoreWalletLink(
    String debtId,
    String walletName, {
    String? paymentId,
  });

  /// Keeps every loan but stops it from counting in wallet balances.
  Future<Result<void, Exception>> detachWallets();
}
