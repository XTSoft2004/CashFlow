import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';

/// Repository contract for moves between the user's own wallets. Notifies its
/// listeners after every change.
abstract interface class WalletTransferRepository implements Listenable {
  /// Newest first.
  Future<Result<List<WalletTransfer>, Exception>> fetchTransfers();
  Future<Result<void, Exception>> addTransfer(WalletTransfer transfer);
  Future<Result<void, Exception>> deleteTransfer(String id);
  Future<Result<void, Exception>> deleteAllTransfers();
}
