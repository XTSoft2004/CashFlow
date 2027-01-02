import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/debt.dart';

@immutable
class DebtReminder {
  const DebtReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
  });

  final String id;
  final String title;
  final String body;
  final DateTime at;
}

/// Hour of the day at which reminders arrive.
const debtReminderHour = 9;

/// Reminders still to come: the day before each open loan is due, and the day
/// itself. Soonest first.
List<DebtReminder> debtReminders(
  List<Debt> debts, {
  required DateTime now,
  required bool hideAmounts,
}) {
  final reminders = <DebtReminder>[];
  for (final debt in debts) {
    final due = debt.dueDate;
    if (due == null || debt.isSettled) continue;
    for (final (daysBefore, day) in const [(1, 'Ngày mai'), (0, 'Hôm nay')]) {
      final at = DateTime(
        due.year,
        due.month,
        due.day - daysBefore,
        debtReminderHour,
      );
      if (!at.isAfter(now)) continue;
      reminders.add(
        DebtReminder(
          id: '${debt.id}-$daysBefore',
          title: debt.direction == DebtDirection.lent
              ? '$day ${debt.person} hẹn trả bạn'
              : '$day bạn hẹn trả ${debt.person}',
          body: hideAmounts
              ? 'Chạm để mở sổ vay nợ.'
              : 'Còn ${CurrencyFormatter.formatVnd(debt.remaining)}. '
                    'Chạm để mở sổ vay nợ.',
          at: at,
        ),
      );
    }
  }
  return reminders..sort((a, b) => a.at.compareTo(b.at));
}
