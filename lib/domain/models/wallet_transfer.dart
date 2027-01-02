import 'package:flutter/foundation.dart';

/// Money moved between two of the user's own wallets. Neither income nor
/// expense, so it only shifts balances and never reaches the reports.
@immutable
class WalletTransfer {
  const WalletTransfer({
    required this.id,
    required this.fromWallet,
    required this.toWallet,
    required this.amount,
    required this.occurredAt,
    this.note,
  }) : assert(amount > 0, 'Amount must be positive'),
       assert(fromWallet != toWallet, 'Wallets must differ');

  final String id;
  final String fromWallet;
  final String toWallet;
  final int amount;
  final DateTime occurredAt;
  final String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WalletTransfer &&
          other.id == id &&
          other.fromWallet == fromWallet &&
          other.toWallet == toWallet &&
          other.amount == amount &&
          other.occurredAt == occurredAt &&
          other.note == note;

  @override
  int get hashCode =>
      Object.hash(id, fromWallet, toWallet, amount, occurredAt, note);
}
