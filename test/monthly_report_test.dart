import 'dart:convert';

import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/ui/features/analytics/export/monthly_report_pdf.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final month = DateTime(2026, 12);
  final income = CashEntry(
    id: 'income',
    title: 'Lương tháng mười hai',
    amount: 9000000,
    type: CashEntryType.income,
    category: 'Salary',
    occurredAt: month.toUtc(),
    walletName: 'Vietcombank',
  );
  final expense = CashEntry(
    id: 'expense',
    title: 'Cà phê sáng',
    amount: 55000,
    type: CashEntryType.expense,
    category: 'Food',
    occurredAt: DateTime(2026, 12, 18, 8),
    note: 'Ghi chú riêng',
  );

  test(
    'a monthly report uses its own month and wallet, excluding pending rows',
    () {
      final analytics = AnalyticsState(
        entries: [
          income,
          expense,
          expense.copyWith(id: 'pending', isPending: true),
          expense.copyWith(id: 'transfer', type: CashEntryType.transfer),
          expense.copyWith(id: 'next', occurredAt: DateTime(2027, 1).toUtc()),
          expense.copyWith(id: 'prior', occurredAt: DateTime(2026, 11, 30)),
        ],
        budgets: const [
          BudgetLimit(id: 'food', limitAmount: 100000, category: 'Food'),
        ],
        filter: const TransactionFilter(datePreset: DateFilterPreset.today),
      );

      final allWallets = analytics.forReportMonth(month);
      expect(allWallets.filteredEntries, [income, expense]);
      expect(allWallets.netBalance, 8945000);
      expect(allWallets.budgetProgressFor(month).single.remaining, 45000);

      final cash = analytics.forReportMonth(month, walletName: 'Tiền mặt');
      expect(cash.filteredEntries, [expense]);
      expect(cash.totalExpense, 55000);
    },
  );

  test('the PDF paginates a long list of transactions', () async {
    final pdf = await MonthlyReportPdf.build(
      AnalyticsState(
        entries: [
          income,
          for (var i = 0; i < 100; i++) expense.copyWith(id: 'expense-$i'),
        ],
      ),
      month,
      hideWalletNames: true,
      includeNotes: true,
    );
    final content = latin1.decode(pdf);
    expect(content, startsWith('%PDF-'));
    expect(
      RegExp(r'/Type\s*/Page\b').allMatches(content).length,
      greaterThan(1),
    );
    expect(MonthlyReportPdf.fileName(month), 'CashFlow-BaoCao-2026-12.pdf');
  });
}
