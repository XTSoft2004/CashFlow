import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';

part 'monthly_report_overview.dart';

typedef _ReportInput = ({
  AnalyticsState state,
  DateTime month,
  Map<String, String> categoryLabels,
  bool hideWalletNames,
  bool includeNotes,
  ByteData regularFont,
  ByteData boldFont,
});

abstract final class MonthlyReportPdf {
  static String monthLabel(DateTime month) =>
      '${month.month.toString().padLeft(2, '0')}/${month.year}';

  static String fileName(DateTime month) =>
      'CashFlow-BaoCao-${month.year}-${month.month.toString().padLeft(2, '0')}.pdf';

  static Future<Uint8List> build(
    AnalyticsState state,
    DateTime month, {
    String? walletName,
    Map<String, String> categoryLabels = const {},
    bool hideWalletNames = false,
    bool includeNotes = false,
  }) async {
    final regularFont = await rootBundle.load(
      'assets/fonts/BricolageGrotesque-Regular.ttf',
    );
    final boldFont = await rootBundle.load(
      'assets/fonts/BricolageGrotesque-Bold.ttf',
    );
    return compute(_render, (
      state: state.forReportMonth(month, walletName: walletName),
      month: month,
      categoryLabels: categoryLabels,
      hideWalletNames: hideWalletNames,
      includeNotes: includeNotes,
      regularFont: regularFont,
      boldFont: boldFont,
    ));
  }

  static Future<Uint8List> _render(_ReportInput input) async {
    final (
      :state,
      :month,
      :categoryLabels,
      :hideWalletNames,
      :includeNotes,
      :regularFont,
      :boldFont,
    ) = input;
    const ink = _ReportPalette.ink;
    const muted = _ReportPalette.muted;
    const rule = _ReportPalette.line;
    final label = monthLabel(month);
    final walletFilter = state.filter.walletName;
    final entries = state.filteredEntries.toList()
      ..sort((a, b) => a.occurredAt.compareTo(b.occurredAt));
    final names = <String, String>{};
    String wallet(String name) => hideWalletNames
        ? names.putIfAbsent(name, () => 'Ví ${names.length + 1}')
        : name;
    String category(String key) =>
        categoryLabels[key] ?? AppColors.categoryLabel(key);
    String money(int value) =>
        CurrencyFormatter.formatThousands(value, separator: '.');
    String day(DateTime date) =>
        "${date.day.toString().padLeft(2, '0')}/$label";

    final byCategory = <String, _Totals>{};
    final byWallet = <String, _Totals>{};
    final byDay = <int, _Totals>{};
    for (final entry in entries) {
      byCategory.putIfAbsent(entry.category, _Totals.new).add(entry);
      byWallet.putIfAbsent(entry.walletName, _Totals.new).add(entry);
      byDay.putIfAbsent(entry.occurredAt.toLocal().day, _Totals.new).add(entry);
    }
    final categories = byCategory.entries.toList()
      ..sort((a, b) => b.value.expense.compareTo(a.value.expense));
    final walletScope = walletFilter == null
        ? 'Tất cả ví'
        : wallet(walletFilter);

    final budgets = walletFilter == null
        ? state.budgetProgressFor(month)
        : const <BudgetProgressItem>[];

    pw.Table table(
      List<String> headers,
      List<List<String>> data, {
      required Set<int> numericColumns,
      Map<int, pw.TableColumnWidth>? widths,
    }) => pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      headerDecoration: const pw.BoxDecoration(color: _ReportPalette.wash),
      headerStyle: const pw.TextStyle(
        color: ink,
        fontWeight: pw.FontWeight.bold,
        fontSize: 9.5,
      ),
      cellStyle: const pw.TextStyle(fontSize: 9),
      cellAlignments: {
        for (final index in numericColumns) index: pw.Alignment.centerRight,
      },
      headerAlignments: {
        for (final index in numericColumns) index: pw.Alignment.centerRight,
      },
      cellAlignment: pw.Alignment.centerLeft,
      headerAlignment: pw.Alignment.centerLeft,
      cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      oddRowDecoration: const pw.BoxDecoration(color: _ReportPalette.paper),
      border: const pw.TableBorder(
        horizontalInside: pw.BorderSide(color: rule, width: 0.5),
      ),
      columnWidths: widths,
      // shortcut: keep exceptionally long free-text cells on one page, allow
      // continuation rows when full-length notes are needed in print.
      cellBuilder: (index, value, _) => pw.Text(
        value.toString(),
        style: const pw.TextStyle(fontSize: 9),
        textAlign: numericColumns.contains(index)
            ? pw.TextAlign.right
            : pw.TextAlign.left,
        maxLines: 12,
        overflow: pw.TextOverflow.clip,
      ),
    );

    List<String> totals(String name, _Totals value) => [
      name,
      '${value.count}',
      money(value.income),
      money(value.expense),
      money(value.income - value.expense),
    ];

    List<pw.Widget> section(String title, pw.Widget body) => [
      pw.NewPage(freeSpace: 78),
      pw.Padding(
        padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
        child: pw.Text(
          title,
          style: const pw.TextStyle(
            fontSize: 13,
            color: ink,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      body,
    ];

    final document = pw.Document(
      title: 'Báo cáo thu chi tháng $label',
      author: 'CashFlow',
      theme: pw.ThemeData.withFont(
        base: pw.Font.ttf(regularFont),
        bold: pw.Font.ttf(boldFont),
      ),
    );
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(34, 30, 34, 30),
        // At most one detail row per page, plus the summary tables.
        maxPages: entries.length + state.budgets.length + 20,
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 9),
          decoration: const pw.BoxDecoration(
            border: pw.Border(top: pw.BorderSide(color: rule)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'CashFlow   /   $label',
                style: const pw.TextStyle(fontSize: 8, color: muted),
              ),
              pw.Text(
                'Trang ${context.pageNumber}/${context.pagesCount}',
                style: const pw.TextStyle(fontSize: 8, color: muted),
              ),
            ],
          ),
        ),
        build: (_) => [
          _MonthlyReportOverview(
            month: month,
            scope: walletScope,
            state: state,
            days: byDay,
            spending: {
              for (final row in categories)
                if (row.value.expense > 0) row.key: row.value.expense,
            },
            categoryLabel: category,
            monthlyBudget: budgets
                .where((item) => item.budget.category == null)
                .firstOrNull,
          ),
          if (entries.isNotEmpty || budgets.isNotEmpty) ...[
            pw.NewPage(),
            _ReportDetailsHeading(label: label, scope: walletScope),
          ],
          if (entries.isNotEmpty) ...[
            ...section(
              'Theo danh mục',
              table(
                ['Danh mục', 'Số lượt', 'Thu', 'Chi', 'Chênh lệch'],
                [
                  for (final row in categories)
                    totals(category(row.key), row.value),
                ],
                numericColumns: {1, 2, 3, 4},
              ),
            ),
            if (walletFilter == null)
              ...section(
                'Theo ví',
                table(
                  ['Ví', 'Số lượt', 'Thu', 'Chi', 'Chênh lệch'],
                  [
                    for (final row in byWallet.entries)
                      totals(wallet(row.key), row.value),
                  ],
                  numericColumns: {1, 2, 3, 4},
                ),
              ),
            ...section(
              'Theo ngày có giao dịch',
              table(
                ['Ngày', 'Số lượt', 'Thu', 'Chi', 'Chênh lệch'],
                [
                  for (final row in byDay.entries)
                    totals(
                      day(DateTime(month.year, month.month, row.key)),
                      row.value,
                    ),
                ],
                numericColumns: {1, 2, 3, 4},
              ),
            ),
          ],
          if (budgets.isNotEmpty)
            ...section(
              'Đối chiếu với hạn mức hiện tại',
              table(
                ['Hạn mức', 'Mức đặt', 'Đã chi', 'Còn lại', 'Đã dùng'],
                [
                  for (final item in budgets)
                    [
                      item.budget.category == null
                          ? 'Tổng chi tháng'
                          : category(item.budget.category!),
                      money(item.budget.limitAmount),
                      money(item.spentAmount),
                      money(item.remaining),
                      '${(item.ratio * 100).toStringAsFixed(0)}%',
                    ],
                ],
                numericColumns: {1, 2, 3, 4},
              ),
            ),
          if (entries.isNotEmpty)
            ...section(
              'Chi tiết giao dịch',
              table(
                ['Ngày', 'Nội dung', 'Danh mục', 'Ví', 'Thu', 'Chi'],
                [
                  for (final entry in entries)
                    [
                      day(entry.occurredAt.toLocal()),
                      [
                        entry.title,
                        if (includeNotes &&
                            entry.note?.trim().isNotEmpty == true)
                          entry.note!,
                      ].join('\n'),
                      category(entry.category),
                      wallet(entry.walletName),
                      entry.type == CashEntryType.income
                          ? money(entry.amount)
                          : '',
                      entry.type == CashEntryType.expense
                          ? money(entry.amount)
                          : '',
                    ],
                ],
                numericColumns: {4, 5},
                widths: const {
                  0: pw.FixedColumnWidth(63),
                  1: pw.FlexColumnWidth(2.5),
                  2: pw.FlexColumnWidth(),
                  3: pw.FlexColumnWidth(),
                  4: pw.FixedColumnWidth(71),
                  5: pw.FixedColumnWidth(71),
                },
              ),
            ),
        ],
      ),
    );
    return document.save();
  }
}

class _Totals {
  int count = 0;
  int income = 0;
  int expense = 0;

  void add(CashEntry entry) {
    switch (entry.type) {
      case CashEntryType.income:
        income += entry.amount;
      case CashEntryType.expense:
        expense += entry.amount;
      case CashEntryType.transfer:
        return;
    }
    count++;
  }
}
