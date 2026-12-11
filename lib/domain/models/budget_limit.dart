import 'package:flutter/foundation.dart';

enum BudgetStatus { safe, warning, exceeded }

/// Immutable spending limit for a category or overall monthly budget (`category == null`).
@immutable
class BudgetLimit {
  const BudgetLimit({
    required this.id,
    required this.limitAmount,
    this.category,
    this.warningThreshold = 0.75,
  }) : assert(limitAmount > 0, 'Limit amount must be positive'),
       assert(
         warningThreshold > 0 && warningThreshold < 1,
         'Warning threshold must be between 0 and 1',
       );

  final String id;
  final String? category;
  final int limitAmount;
  final double warningThreshold;

  String get displayName => category ?? 'Tổng chi tháng';

  double ratioFor(int spentAmount) {
    if (limitAmount <= 0) return 0;
    return spentAmount / limitAmount;
  }

  BudgetStatus statusFor(int spentAmount) {
    final ratio = ratioFor(spentAmount);
    if (ratio >= 1.0) return BudgetStatus.exceeded;
    if (ratio >= warningThreshold) return BudgetStatus.warning;
    return BudgetStatus.safe;
  }

  BudgetLimit copyWith({
    String? id,
    String? category,
    int? limitAmount,
    double? warningThreshold,
  }) {
    return BudgetLimit(
      id: id ?? this.id,
      category: category ?? this.category,
      limitAmount: limitAmount ?? this.limitAmount,
      warningThreshold: warningThreshold ?? this.warningThreshold,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is BudgetLimit &&
            other.id == id &&
            other.category == category &&
            other.limitAmount == limitAmount &&
            other.warningThreshold == warningThreshold;
  }

  @override
  int get hashCode => Object.hash(id, category, limitAmount, warningThreshold);
}
