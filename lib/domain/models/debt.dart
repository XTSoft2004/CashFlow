import 'package:flutter/foundation.dart';

enum DebtDirection {
  /// The user lent money and is owed it back.
  lent,

  /// The user borrowed money and owes it.
  borrowed,
}

/// One repayment of a [Debt], in part or in full.
@immutable
class DebtPayment {
  const DebtPayment({
    required this.id,
    required this.amount,
    required this.paidAt,
    this.walletName,
  }) : assert(amount > 0, 'Amount must be positive');

  final String id;
  final int amount;
  final DateTime paidAt;

  /// Null when the repayment should leave every balance alone.
  final String? walletName;
}

/// Money lent to or borrowed from someone. Neither income nor expense: it only
/// shifts wallet balances and never reaches budgets or reports.
@immutable
class Debt {
  const Debt({
    required this.id,
    required this.person,
    required this.direction,
    required this.amount,
    required this.startedAt,
    this.dueDate,
    this.walletName,
    this.note,
    this.payments = const [],
  }) : assert(amount > 0, 'Amount must be positive');

  final String id;
  final String person;
  final DebtDirection direction;
  final int amount;
  final DateTime startedAt;

  /// Calendar day the money should be back, without a time.
  final DateTime? dueDate;

  /// Null when the loan should leave every balance alone, such as one made
  /// before the app was in use.
  final String? walletName;
  final String? note;

  /// Newest first.
  final List<DebtPayment> payments;

  int get paid => payments.fold(0, (sum, p) => sum + p.amount);
  int get remaining => amount - paid;
  bool get isSettled => remaining <= 0;

  /// Days from [now] to the due date: negative when overdue, null without one.
  int? daysLeft(DateTime now) {
    final due = dueDate;
    if (due == null) return null;
    return DateTime.utc(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  }

  Debt withWallet(String? walletName) => Debt(
    id: id,
    person: person,
    direction: direction,
    amount: amount,
    startedAt: startedAt,
    dueDate: dueDate,
    walletName: walletName,
    note: note,
    payments: payments,
  );

  /// Adds what this loan and its repayments did to each wallet.
  void applyTo(Map<String, int> balances) {
    void add(String? wallet, int delta) {
      if (wallet != null) balances[wallet] = (balances[wallet] ?? 0) + delta;
    }

    final sign = direction == DebtDirection.lent ? -1 : 1;
    add(walletName, sign * amount);
    for (final p in payments) {
      add(p.walletName, -sign * p.amount);
    }
  }
}

/// A moment money changed hands over a [debt]: the loan itself, or one
/// [payment] of it. This is what the ledger lists.
@immutable
class DebtMove {
  const DebtMove(this.debt, [this.payment]);

  final Debt debt;
  final DebtPayment? payment;

  String get id => payment?.id ?? debt.id;
  int get amount => payment?.amount ?? debt.amount;
  DateTime get occurredAt => payment?.paidAt ?? debt.startedAt;
  String? get walletName =>
      payment == null ? debt.walletName : payment!.walletName;

  /// Every loan and repayment in [debts], newest first.
  static List<DebtMove> listFrom(List<Debt> debts) => [
    for (final debt in debts) ...[
      for (final payment in debt.payments) DebtMove(debt, payment),
      DebtMove(debt),
    ],
  ]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
}
