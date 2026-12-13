import 'package:flutter/foundation.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

enum RecurringFrequency { daily, weekly, monthly, yearly }

extension RecurringFrequencyLabel on RecurringFrequency {
  String get label => switch (this) {
    RecurringFrequency.daily => 'Hằng ngày',
    RecurringFrequency.weekly => 'Hằng tuần',
    RecurringFrequency.monthly => 'Hằng tháng',
    RecurringFrequency.yearly => 'Hằng năm',
  };

  DateTime addTo(DateTime from) => switch (this) {
    RecurringFrequency.daily => from.add(const Duration(days: 1)),
    RecurringFrequency.weekly => from.add(const Duration(days: 7)),
    RecurringFrequency.monthly => _clampedDate(
      from.year,
      from.month + 1,
      from.day,
      from.hour,
      from.minute,
    ),
    RecurringFrequency.yearly => _clampedDate(
      from.year + 1,
      from.month,
      from.day,
      from.hour,
      from.minute,
    ),
  };
}

int _daysInMonth(int year, int month) {
  // DateTime(year, month + 1, 0) yields the last day of `month`.
  return DateTime(year, month + 1, 0).day;
}

DateTime _clampedDate(
  int year,
  int month,
  int targetDay,
  int hour,
  int minute,
) {
  final normalized = DateTime(year, month, 1);
  final maxDay = _daysInMonth(normalized.year, normalized.month);
  final day = targetDay.clamp(1, maxDay);
  return DateTime(normalized.year, normalized.month, day, hour, minute);
}

@immutable
class TransactionTemplate {
  const TransactionTemplate({
    required this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.category,
    required this.walletName,
    this.note,
    this.isRecurring = false,
    this.frequency = RecurringFrequency.monthly,
    this.weekday,
    this.dayOfMonth,
    this.monthOfYear,
    this.hour,
    this.minute,
    this.nextRunAt,
    this.lastRunAt,
  });

  final String id;
  final String title;
  final int amount;
  final CashEntryType type;
  final String category;
  final String walletName;
  final String? note;
  final bool isRecurring;
  final RecurringFrequency frequency;
  final int? weekday;
  final int? dayOfMonth;
  final int? monthOfYear;
  final int? hour;
  final int? minute;
  final DateTime? nextRunAt;
  final DateTime? lastRunAt;

  /// Computes the next scheduled run strictly after [from] respecting
  /// [frequency], [weekday], [dayOfMonth], [monthOfYear], [hour], and [minute].
  DateTime nextAfter(DateTime from) {
    final h = hour ?? from.hour;
    final m = minute ?? from.minute;
    switch (frequency) {
      case RecurringFrequency.daily:
        final today = DateTime(from.year, from.month, from.day, h, m);
        return today.isAfter(from)
            ? today
            : today.add(const Duration(days: 1));
      case RecurringFrequency.weekly:
        final targetWd = (weekday ?? from.weekday).clamp(1, 7);
        var diff = (targetWd - from.weekday) % 7;
        if (diff < 0) diff += 7;
        var candidate = DateTime(
          from.year,
          from.month,
          from.day + diff,
          h,
          m,
        );
        if (!candidate.isAfter(from)) {
          candidate = candidate.add(const Duration(days: 7));
        }
        return candidate;
      case RecurringFrequency.monthly:
        final targetDay = (dayOfMonth ?? from.day).clamp(1, 31);
        var candidate = _clampedDate(from.year, from.month, targetDay, h, m);
        if (!candidate.isAfter(from)) {
          candidate = _clampedDate(from.year, from.month + 1, targetDay, h, m);
        }
        return candidate;
      case RecurringFrequency.yearly:
        final targetMonth = (monthOfYear ?? from.month).clamp(1, 12);
        final targetDay = (dayOfMonth ?? from.day).clamp(1, 31);
        var candidate = _clampedDate(from.year, targetMonth, targetDay, h, m);
        if (!candidate.isAfter(from)) {
          candidate = _clampedDate(from.year + 1, targetMonth, targetDay, h, m);
        }
        return candidate;
    }
  }

  TransactionTemplate copyWith({
    String? id,
    String? title,
    int? amount,
    CashEntryType? type,
    String? category,
    String? walletName,
    String? note,
    bool? isRecurring,
    RecurringFrequency? frequency,
    int? weekday,
    int? dayOfMonth,
    int? monthOfYear,
    int? hour,
    int? minute,
    DateTime? nextRunAt,
    DateTime? lastRunAt,
  }) {
    return TransactionTemplate(
      id: id ?? this.id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      walletName: walletName ?? this.walletName,
      note: note ?? this.note,
      isRecurring: isRecurring ?? this.isRecurring,
      frequency: frequency ?? this.frequency,
      weekday: weekday ?? this.weekday,
      dayOfMonth: dayOfMonth ?? this.dayOfMonth,
      monthOfYear: monthOfYear ?? this.monthOfYear,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      nextRunAt: nextRunAt ?? this.nextRunAt,
      lastRunAt: lastRunAt ?? this.lastRunAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'amount': amount,
    'type': type.name,
    'category': category,
    'walletName': walletName,
    'note': note,
    'isRecurring': isRecurring,
    'frequency': frequency.name,
    'weekday': weekday,
    'dayOfMonth': dayOfMonth,
    'monthOfYear': monthOfYear,
    'hour': hour,
    'minute': minute,
    'nextRunAt': nextRunAt?.toIso8601String(),
    'lastRunAt': lastRunAt?.toIso8601String(),
  };

  factory TransactionTemplate.fromJson(Map<String, dynamic> json) {
    final typeRaw = json['type']?.toString();
    final freqRaw = json['frequency']?.toString();
    return TransactionTemplate(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      type: typeRaw == CashEntryType.income.name
          ? CashEntryType.income
          : CashEntryType.expense,
      category: json['category']?.toString() ?? 'Other',
      walletName: json['walletName']?.toString() ?? 'Tiền mặt',
      note: json['note']?.toString(),
      isRecurring: json['isRecurring'] == true,
      frequency: RecurringFrequency.values.firstWhere(
        (f) => f.name == freqRaw,
        orElse: () => RecurringFrequency.monthly,
      ),
      weekday: (json['weekday'] as num?)?.toInt(),
      dayOfMonth: (json['dayOfMonth'] as num?)?.toInt(),
      monthOfYear: (json['monthOfYear'] as num?)?.toInt(),
      hour: (json['hour'] as num?)?.toInt(),
      minute: (json['minute'] as num?)?.toInt(),
      nextRunAt: DateTime.tryParse(json['nextRunAt']?.toString() ?? ''),
      lastRunAt: DateTime.tryParse(json['lastRunAt']?.toString() ?? ''),
    );
  }
}
