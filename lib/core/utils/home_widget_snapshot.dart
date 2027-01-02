import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

/// Compact transaction item rendered inside Android Home Screen widgets.
class HomeWidgetEntryPreview {
  const HomeWidgetEntryPreview({
    required this.id,
    required this.title,
    required this.amount,
    required this.isIncome,
    required this.isPending,
    required this.walletName,
    required this.timeLabel,
    this.photoPaths = const [],
    this.photoCount = 0,
  });

  final String id;
  final String title;
  final int amount;
  final bool isIncome;
  final bool isPending;
  final String walletName;
  final String timeLabel;
  final List<String> photoPaths;
  final int photoCount;

  String? get photoPath => photoPaths.isNotEmpty ? photoPaths.first : null;

  Map<String, Object?> toMap() => <String, Object?>{
    'id': id,
    'title': title,
    'amount': amount,
    'isIncome': isIncome,
    'isPending': isPending,
    'walletName': walletName,
    'timeLabel': timeLabel,
    'photoPath': photoPath,
    'photoPaths': photoPaths,
    'photoCount': photoCount,
  };
}

/// Live snapshot prepared for Android AppWidget / iOS WidgetKit home screen widgets.
class HomeWidgetSnapshot {
  const HomeWidgetSnapshot({
    required this.todayExpense,
    this.todayIncome = 0,
    required this.todayCount,
    required this.monthExpense,
    required this.monthIncome,
    this.monthlyBudgetLimit,
    required this.monthlyBudgetRemaining,
    this.recentEntries = const [],
    this.updatedAtLabel = '',
  });

  final int todayExpense;
  final int todayIncome;
  final int todayCount;
  final int monthExpense;
  final int monthIncome;
  final int? monthlyBudgetLimit;
  final int? monthlyBudgetRemaining;
  final List<HomeWidgetEntryPreview> recentEntries;
  final String updatedAtLabel;

  int get monthNet => monthIncome - monthExpense;

  Map<String, Object?> toMap() => <String, Object?>{
    'todayExpense': todayExpense,
    'todayIncome': todayIncome,
    'todayCount': todayCount,
    'monthExpense': monthExpense,
    'monthIncome': monthIncome,
    'monthNet': monthNet,
    'monthlyBudgetLimit': monthlyBudgetLimit,
    'monthlyBudgetRemaining': monthlyBudgetRemaining,
    'recentEntries': recentEntries.map((e) => e.toMap()).toList(),
    'updatedAtLabel': updatedAtLabel,
  };

  factory HomeWidgetSnapshot.fromData({
    required List<CashEntry> entries,
    required List<BudgetLimit> budgets,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    var todayExp = 0;
    var todayInc = 0;
    var todayCnt = 0;
    var monthExp = 0;
    var monthInc = 0;

    for (final e in entries) {
      if (e.isPending) continue;
      final d = e.occurredAt;
      final isSameDay =
          d.year == ref.year && d.month == ref.month && d.day == ref.day;
      final isSameMonth = d.year == ref.year && d.month == ref.month;

      if (isSameDay) {
        todayCnt++;
        if (e.type == CashEntryType.expense) {
          todayExp += e.amount;
        } else if (e.type == CashEntryType.income) {
          todayInc += e.amount;
        }
      }
      if (isSameMonth) {
        if (e.type == CashEntryType.expense) {
          monthExp += e.amount;
        } else if (e.type == CashEntryType.income) {
          monthInc += e.amount;
        }
      }
    }

    BudgetLimit? monthlyBudget;
    for (final b in budgets) {
      if (b.category == null) {
        monthlyBudget = b;
        break;
      }
    }

    final sorted = List<CashEntry>.from(entries)
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    final recent = sorted.map((e) {
      final d = e.occurredAt;
      final hh = d.hour.toString().padLeft(2, '0');
      final mm = d.minute.toString().padLeft(2, '0');
      final isToday =
          d.year == ref.year && d.month == ref.month && d.day == ref.day;
      final datePart = isToday
          ? ''
          : '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} · ';
      return HomeWidgetEntryPreview(
        id: e.id,
        title: e.title,
        amount: e.amount,
        isIncome: e.type == CashEntryType.income,
        isPending: e.isPending,
        walletName: e.walletName,
        timeLabel: '$datePart$hh:$mm',
        photoPaths: e.photoPaths.take(3).toList(growable: false),
        photoCount: e.photoPaths.length,
      );
    }).toList();

    final hh = ref.hour.toString().padLeft(2, '0');
    final mm = ref.minute.toString().padLeft(2, '0');

    return HomeWidgetSnapshot(
      todayExpense: todayExp,
      todayIncome: todayInc,
      todayCount: todayCnt,
      monthExpense: monthExp,
      monthIncome: monthInc,
      monthlyBudgetLimit: monthlyBudget?.limitAmount,
      monthlyBudgetRemaining:
          monthlyBudget != null ? monthlyBudget.limitAmount - monthExp : null,
      recentEntries: recent,
      updatedAtLabel: '$hh:$mm',
    );
  }
}
