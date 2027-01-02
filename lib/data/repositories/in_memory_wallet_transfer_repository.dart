import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/wallet_transfer.dart';
import 'package:cash_flow/domain/repositories/wallet_transfer_repository.dart';

class InMemoryWalletTransferRepository extends ChangeNotifier
    implements WalletTransferRepository {
  final List<WalletTransfer> _transfers = [];

  @override
  Future<Result<List<WalletTransfer>, Exception>> fetchTransfers() async => Ok(
    List.of(_transfers)..sort((a, b) => b.occurredAt.compareTo(a.occurredAt)),
  );

  @override
  Future<Result<void, Exception>> addTransfer(WalletTransfer transfer) async {
    _transfers.add(transfer);
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> deleteTransfer(String id) async {
    _transfers.removeWhere((t) => t.id == id);
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> deleteAllTransfers() async {
    _transfers.clear();
    notifyListeners();
    return const Ok(null);
  }
}
