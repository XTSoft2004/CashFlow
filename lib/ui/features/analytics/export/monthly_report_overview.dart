part of 'monthly_report_pdf.dart';

abstract final class _ReportPalette {
  static final ink = PdfColor.fromInt(AppColors.ink.toARGB32());
  static final muted = PdfColor.fromInt(AppColors.lightInkSecondary.toARGB32());
  static final paper = PdfColor.fromInt(AppColors.lightCanvas.toARGB32());
  static final warm = PdfColor.fromInt(AppColors.cream.toARGB32());
  static final gold = PdfColor.fromInt(AppColors.gold.toARGB32());
  static final cool = PdfColor.fromInt(AppColors.inkSoft.toARGB32());
  static final income = PdfColor.fromInt(AppColors.income.toARGB32());
  static final expense = PdfColor.fromInt(AppColors.expense.toARGB32());
  static const wash = PdfColor.fromInt(0xFFEEF0F8);
  static const line = PdfColor.fromInt(0xFFDBDDEA);
}

String _vnd(int amount) =>
    CurrencyFormatter.formatThousands(amount, separator: '.');

pw.Text _reportText(
  String text, {
  double size = 10,
  bool bold = false,
  PdfColor? color,
  int? maxLines,
}) => pw.Text(
  text,
  maxLines: maxLines,
  style: pw.TextStyle(
    color: color ?? _ReportPalette.ink,
    fontSize: size,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
  ),
);

pw.BoxDecoration _reportFrame({PdfColor color = PdfColors.white}) =>
    pw.BoxDecoration(
      color: color,
      border: pw.Border.all(color: _ReportPalette.line, width: 0.6),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
    );

class _MonthlyReportOverview extends pw.StatelessWidget {
  _MonthlyReportOverview({
    required this.month,
    required this.scope,
    required this.state,
    required this.days,
    required this.spending,
    required this.categoryLabel,
    required this.monthlyBudget,
  });

  final DateTime month;
  final String scope;
  final AnalyticsState state;
  final Map<int, _Totals> days;
  final Map<String, int> spending;
  final String Function(String) categoryLabel;
  final BudgetProgressItem? monthlyBudget;

  @override
  pw.Widget build(pw.Context context) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.stretch,
    children: [
      _ReportMasthead(month: month, scope: scope),
      pw.SizedBox(height: 15),
      pw.Row(
        children: [
          pw.Expanded(
            flex: 6,
            child: _ReportMetric(
              label: 'Chênh lệch thu chi',
              value: state.netBalance,
              accent: state.netBalance < 0
                  ? _ReportPalette.expense
                  : _ReportPalette.ink,
              highlighted: true,
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            flex: 5,
            child: _ReportMetric(
              label: 'Tổng thu',
              value: state.totalIncome,
              accent: _ReportPalette.income,
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            flex: 5,
            child: _ReportMetric(
              label: 'Tổng chi',
              value: state.totalExpense,
              accent: _ReportPalette.expense,
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 15),
      _ReportTrend(month: month, days: days),
      pw.SizedBox(height: 15),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Expanded(
            flex: 6,
            child: _CategoryHighlights(
              spending: spending,
              categoryLabel: categoryLabel,
              totalExpense: state.totalExpense,
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(
            flex: 5,
            child: _MonthHighlights(
              state: state,
              budget: monthlyBudget,
              days: days,
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 14),
      _reportText(
        'Tổng hợp thu chi đã xác nhận. Chuyển khoản, vay nợ và chỉnh số dư nằm ngoài phạm vi báo cáo.',
        size: 8.5,
        color: _ReportPalette.muted,
      ),
    ],
  );
}

class _ReportMasthead extends pw.StatelessWidget {
  _ReportMasthead({required this.month, required this.scope});

  final DateTime month;
  final String scope;

  @override
  pw.Widget build(pw.Context context) => pw.ClipRRect(
    horizontalRadius: 12,
    verticalRadius: 12,
    child: pw.CustomPaint(
      painter: (canvas, size) {
        canvas
          ..setFillColor(_ReportPalette.ink)
          ..drawRect(0, 0, size.x, size.y)
          ..fillPath()
          ..setStrokeColor(_ReportPalette.cool)
          ..setLineWidth(0.8);
        final center = size.x - 38;
        final middle = size.y / 2 + 6;
        for (final radius in [48.0, 62.0, 76.0, 90.0, 104.0]) {
          canvas
            ..moveTo(center - radius, middle)
            ..lineTo(center, middle + radius)
            ..lineTo(center + radius, middle)
            ..lineTo(center, middle - radius)
            ..strokePath(close: true);
        }
        canvas
          ..setFillColor(_ReportPalette.gold)
          ..drawRect(0, 0, size.x, 3.5)
          ..fillPath();
      },
      child: pw.Container(
        height: 133,
        padding: const pw.EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: pw.Row(
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  _reportText(
                    'CASHFLOW',
                    size: 10,
                    bold: true,
                    color: _ReportPalette.gold,
                  ),
                  pw.SizedBox(height: 7),
                  pw.FittedBox(
                    fit: pw.BoxFit.scaleDown,
                    alignment: pw.Alignment.centerLeft,
                    child: _reportText(
                      'Báo cáo thu chi',
                      size: 31,
                      bold: true,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  _reportText(
                    '$scope   •   Đơn vị VND',
                    size: 10,
                    color: PdfColors.white,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            pw.SizedBox(width: 16),
            pw.Container(
              width: 120,
              padding: const pw.EdgeInsets.fromLTRB(10, 10, 10, 11),
              decoration: pw.BoxDecoration(
                color: _ReportPalette.ink,
                border: pw.Border.all(color: _ReportPalette.gold, width: 0.8),
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  _reportText(
                    'KỲ BÁO CÁO',
                    size: 8,
                    bold: true,
                    color: _ReportPalette.gold,
                  ),
                  pw.SizedBox(height: 3),
                  _reportText(
                    MonthlyReportPdf.monthLabel(month),
                    size: 18,
                    bold: true,
                    color: PdfColors.white,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReportMetric extends pw.StatelessWidget {
  _ReportMetric({
    required this.label,
    required this.value,
    required this.accent,
    this.highlighted = false,
  });

  final String label;
  final int value;
  final PdfColor accent;
  final bool highlighted;

  @override
  pw.Widget build(pw.Context context) => pw.Container(
    height: 78,
    padding: const pw.EdgeInsets.fromLTRB(13, 12, 13, 12),
    decoration: _reportFrame(
      color: highlighted ? _ReportPalette.warm : PdfColors.white,
    ),
    child: pw.Column(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _reportText(label, size: 10, bold: true, color: _ReportPalette.muted),
        pw.SizedBox(height: 6),
        pw.FittedBox(
          fit: pw.BoxFit.scaleDown,
          alignment: pw.Alignment.centerLeft,
          child: _reportText(
            _vnd(value),
            size: highlighted ? 25 : 21,
            bold: true,
            color: accent,
          ),
        ),
      ],
    ),
  );
}

class _ReportTrend extends pw.StatelessWidget {
  _ReportTrend({required this.month, required this.days});

  final DateTime month;
  final Map<int, _Totals> days;

  @override
  pw.Widget build(pw.Context context) {
    final lastDay = DateTime(month.year, month.month + 1, 0).day;
    final periods = List.generate((lastDay + 6) ~/ 7, (_) => _Totals());
    for (final MapEntry(key: day, value: amount) in days.entries) {
      final period = periods[(day - 1) ~/ 7];
      period.income += amount.income;
      period.expense += amount.expense;
    }
    final peak = periods.fold(0, (peak, period) {
      final bigger = period.income > period.expense
          ? period.income
          : period.expense;
      return bigger > peak ? bigger : peak;
    });
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: _reportFrame(),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _reportText('Nhịp thu chi trong tháng', size: 15, bold: true),
              pw.Row(
                children: [
                  _legend('Thu', _ReportPalette.income),
                  pw.SizedBox(width: 12),
                  _legend('Chi', _ReportPalette.expense),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          _reportText(
            'Tổng tiền theo từng nhóm ngày trong tháng',
            size: 9,
            color: _ReportPalette.muted,
          ),
          pw.SizedBox(height: 14),
          if (peak == 0)
            pw.Container(
              height: 118,
              alignment: pw.Alignment.center,
              color: _ReportPalette.paper,
              child: _reportText(
                days.isEmpty
                    ? 'Chưa có giao dịch thu chi đã xác nhận.'
                    : 'Các giao dịch trong tháng có tổng giá trị 0 VND.',
                color: _ReportPalette.muted,
              ),
            )
          else
            _TrendBars(periods: periods, peak: peak, lastDay: lastDay),
        ],
      ),
    );
  }

  pw.Widget _legend(String label, PdfColor color) => pw.Row(
    children: [
      pw.Container(width: 7, height: 7, color: color),
      pw.SizedBox(width: 4),
      _reportText(label, size: 8.5, color: _ReportPalette.muted),
    ],
  );
}

class _TrendBars extends pw.StatelessWidget {
  _TrendBars({
    required this.periods,
    required this.peak,
    required this.lastDay,
  });

  static const _height = 126.0;
  static const _gridCount = 4;

  final List<_Totals> periods;
  final int peak;
  final int lastDay;

  @override
  pw.Widget build(pw.Context context) {
    final minStep = (peak + _gridCount - 1) ~/ _gridCount;
    var magnitude = 1;
    while (magnitude * 10 <= minStep) {
      magnitude *= 10;
    }
    final step =
        [1, 2, 5, 10].firstWhere((value) => value * magnitude >= minStep) *
        magnitude;
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 37,
          height: _height + 1,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              for (var i = _gridCount; i >= 0; i--)
                _reportText(
                  i == 0 ? '0' : CurrencyFormatter.formatCompactVnd(step * i),
                  size: 8,
                  color: _ReportPalette.muted,
                ),
            ],
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.LayoutBuilder(
                builder: (_, constraints) => pw.CustomPaint(
                  size: PdfPoint(constraints!.maxWidth, _height),
                  painter: (canvas, size) =>
                      _paint(canvas, size, step * _gridCount),
                ),
              ),
              pw.SizedBox(height: 7),
              pw.Row(
                children: [
                  for (var i = 0; i < periods.length; i++)
                    pw.Expanded(
                      child: pw.Center(
                        child: _reportText(
                          '${i * 7 + 1}-${i == periods.length - 1 ? lastDay : (i + 1) * 7}',
                          size: 8.5,
                          color: _ReportPalette.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _paint(PdfGraphics canvas, PdfPoint size, int scale) {
    const inset = 4.0;
    const barWidth = 13.0;
    final usableHeight = size.y - inset * 2;
    final groupWidth = size.x / periods.length;
    canvas
      ..setStrokeColor(_ReportPalette.line)
      ..setLineWidth(0.55);
    for (var i = 0; i <= _gridCount; i++) {
      final y = inset + i * usableHeight / _gridCount;
      canvas
        ..moveTo(0, y)
        ..lineTo(size.x, y)
        ..strokePath();
    }
    for (final (index, period) in periods.indexed) {
      final center = groupWidth * (index + 0.5);
      for (final (offset, value, color) in [
        (-barWidth - 2, period.income, _ReportPalette.income),
        (2.0, period.expense, _ReportPalette.expense),
      ]) {
        if (value == 0) continue;
        final height = value * usableHeight / scale;
        canvas
          ..setFillColor(color)
          ..drawRect(center + offset, inset, barWidth, height)
          ..fillPath();
      }
    }
  }
}

class _CategoryHighlights extends pw.StatelessWidget {
  _CategoryHighlights({
    required this.spending,
    required this.categoryLabel,
    required this.totalExpense,
  });

  final Map<String, int> spending;
  final String Function(String) categoryLabel;
  final int totalExpense;

  @override
  pw.Widget build(pw.Context context) {
    final categories = spending.entries.take(3);
    final remainder =
        totalExpense - categories.fold<int>(0, (sum, row) => sum + row.value);
    final bars = <(String, int)>[
      for (final row in categories) (categoryLabel(row.key), row.value),
      if (remainder > 0) ('Danh mục còn lại', remainder),
    ];
    final colors = [
      _ReportPalette.ink,
      _ReportPalette.gold,
      _ReportPalette.income,
      _ReportPalette.muted,
    ];
    return pw.Container(
      height: 183,
      padding: const pw.EdgeInsets.all(14),
      decoration: _reportFrame(),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _reportText('Chi theo danh mục', size: 13, bold: true),
          pw.SizedBox(height: 3),
          _reportText(
            'Tỷ trọng trên tổng chi',
            size: 8.5,
            color: _ReportPalette.muted,
          ),
          pw.SizedBox(height: 10),
          if (bars.isEmpty)
            _reportText(
              'Tháng này chưa có khoản chi.',
              color: _ReportPalette.muted,
            ),
          for (final (index, (label, amount)) in bars.indexed) ...[
            pw.Row(
              children: [
                pw.Expanded(child: _reportText(label, size: 9, maxLines: 1)),
                pw.SizedBox(width: 5),
                _reportText(_vnd(amount), size: 9, bold: true),
                pw.SizedBox(
                  width: 32,
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: _reportText(
                      '${(amount * 100 / totalExpense).toStringAsFixed(0)}%',
                      size: 8,
                      color: _ReportPalette.muted,
                    ),
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 3),
            _ReportTrack(fraction: amount / totalExpense, color: colors[index]),
            pw.SizedBox(height: 7),
          ],
        ],
      ),
    );
  }
}

class _MonthHighlights extends pw.StatelessWidget {
  _MonthHighlights({
    required this.state,
    required this.budget,
    required this.days,
  });

  final AnalyticsState state;
  final BudgetProgressItem? budget;
  final Map<int, _Totals> days;

  @override
  pw.Widget build(pw.Context context) {
    final monthlyBudget = budget;
    final savings = state.totalIncome > 0
        ? '${(state.savingsRate * 100).toStringAsFixed(0)}%'
        : '-';
    var topDay = 0;
    var topExpense = 0;
    if (monthlyBudget == null) {
      for (final MapEntry(key: day, value: total) in days.entries) {
        if (total.expense > topExpense) {
          topDay = day;
          topExpense = total.expense;
        }
      }
    }
    return pw.Container(
      height: 183,
      padding: const pw.EdgeInsets.all(14),
      decoration: _reportFrame(color: _ReportPalette.paper),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _reportText('Chỉ số trong tháng', size: 13, bold: true),
          pw.SizedBox(height: 13),
          pw.Row(
            children: [
              pw.Expanded(child: _stat('Giao dịch', '${state.filteredCount}')),
              pw.Expanded(child: _stat('Tỷ lệ tiết kiệm', savings)),
            ],
          ),
          if (monthlyBudget != null) ...[
            pw.SizedBox(height: 10),
            pw.Divider(color: _ReportPalette.line),
            pw.SizedBox(height: 5),
            _reportText('Hạn mức tổng hiện tại', size: 9, bold: true),
            pw.SizedBox(height: 4),
            _reportText(
              '${_vnd(monthlyBudget.spentAmount)} / ${_vnd(monthlyBudget.budget.limitAmount)} VND',
              size: 9,
              color: _ReportPalette.muted,
              maxLines: 2,
            ),
            pw.SizedBox(height: 5),
            _ReportTrack(
              fraction: monthlyBudget.ratio.clamp(0.0, 1.0),
              color: monthlyBudget.remaining < 0
                  ? _ReportPalette.expense
                  : _ReportPalette.gold,
            ),
            pw.SizedBox(height: 4),
            _reportText(
              'Đã dùng ${(monthlyBudget.ratio * 100).toStringAsFixed(0)}%',
              size: 8,
              color: _ReportPalette.muted,
            ),
          ] else if (topDay > 0) ...[
            pw.SizedBox(height: 10),
            pw.Divider(color: _ReportPalette.line),
            pw.SizedBox(height: 5),
            _reportText('Ngày chi nhiều nhất', size: 9, bold: true),
            pw.SizedBox(height: 4),
            _reportText(
              'Ngày $topDay  •  ${_vnd(topExpense)} VND',
              size: 9,
              color: _ReportPalette.muted,
            ),
          ],
        ],
      ),
    );
  }

  pw.Widget _stat(String label, String value) => pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      _reportText(value, size: 21, bold: true),
      pw.SizedBox(height: 2),
      _reportText(label, size: 8.5, color: _ReportPalette.muted),
    ],
  );
}

class _ReportTrack extends pw.StatelessWidget {
  _ReportTrack({required this.fraction, required this.color});

  final double fraction;
  final PdfColor color;

  @override
  pw.Widget build(pw.Context context) => pw.LayoutBuilder(
    builder: (_, constraints) => pw.Container(
      height: 4,
      alignment: pw.Alignment.centerLeft,
      color: _ReportPalette.wash,
      child: pw.Container(
        width: constraints!.maxWidth * fraction,
        height: 4,
        color: color,
      ),
    ),
  );
}

class _ReportDetailsHeading extends pw.StatelessWidget {
  _ReportDetailsHeading({required this.label, required this.scope});

  final String label;
  final String scope;

  @override
  pw.Widget build(pw.Context context) => pw.Container(
    padding: const pw.EdgeInsets.fromLTRB(14, 12, 14, 13),
    decoration: pw.BoxDecoration(
      color: _ReportPalette.paper,
      border: pw.Border(
        left: pw.BorderSide(color: _ReportPalette.gold, width: 3),
      ),
    ),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        _reportText('Bảng đối chiếu', size: 19, bold: true),
        pw.SizedBox(width: 16),
        pw.Expanded(
          child: pw.Align(
            alignment: pw.Alignment.centerRight,
            child: _reportText(
              '$label  /  $scope',
              color: _ReportPalette.muted,
              maxLines: 1,
            ),
          ),
        ),
      ],
    ),
  );
}
