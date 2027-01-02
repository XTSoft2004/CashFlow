import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/ui/features/debt/views/widgets/debt_move_list_item.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/calendar_day_cell.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_calendar_view.dart';

CashEntry _entry(
  String title,
  int amount,
  int day, {
  bool income = false,
  List<String> photos = const [],
}) =>
    CashEntry(
      photoPaths: photos,
      id: title,
      title: title,
      amount: amount,
      type: income ? CashEntryType.income : CashEntryType.expense,
      category: 'Ăn uống',
      occurredAt: DateTime(2026, 8, day, 9),
    );

Future<void> _pump(
  WidgetTester tester, {
  Size size = const Size(448, 997),
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  DateTime? selected;
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => TransactionCalendarView(
              // Starts on a Saturday: six rows.
              focusedMonth: DateTime(2026, 8),
              selectedDay: selected,
              entries: [
                _entry('Phở bò', 60000, 20),
                _entry('Tiền nhà', 4600000, 5, photos: [_photo]),
                _entry('Thưởng', 2000000, 5, income: true),
              ],
              transfers: const [],
              debtMoves: DebtMove.listFrom([_loan]),
              onTapDebt: (m) => _tappedDebts.add(m.debt.id),
              onSelectDay: (d) => setState(() => selected = d),
              onChangeMonth: (_) {},
              onPickMonth: (_) {},
              onDeleteEntry: (_) {},
              onTapTransfer: (_) {},
              onDeleteTransfer: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _tappedDebts = <String>[];

final _loan = Debt(
  id: 'loan',
  person: 'Minh',
  direction: DebtDirection.lent,
  amount: 2000000,
  startedAt: DateTime(2026, 8, 5),
  payments: [
    DebtPayment(id: 'pay', amount: 500000, paidAt: DateTime(2026, 8, 12, 8)),
  ],
);

// Any file that exists will do: the cell checks the path, not the picture.
const _photo = 'assets/icons/banknote.png';

Finder _day(int day) => find.byWidgetPredicate(
  (w) => w is CalendarDayCell && w.day == day,
);

void main() {
  test('cell amounts are short and use a decimal comma', () {
    expect(compactVnd(54000), '54k');
    expect(compactVnd(999600), '1tr');
    expect(compactVnd(4614000), '4,6tr');
    expect(compactVnd(45000000), '45tr');
  });

  testWidgets('the chosen day lists its entries under the grid', (
    tester,
  ) async {
    await _pump(tester);
    // Nothing tapped yet: the month's latest day with entries.
    expect(find.text('Phở bò'), findsOneWidget);
    expect(find.text('Tiền nhà'), findsNothing);
    expect(
      find.descendant(of: _day(5), matching: find.text('-4,6tr')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _day(5), matching: find.text('+2tr')),
      findsOneWidget,
    );

    // A photo shares the cell with the number and amounts.
    expect(
      find.descendant(of: _day(5), matching: find.byType(Image)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: _day(5), matching: find.text('5')),
      findsOneWidget,
    );

    await tester.tap(_day(5));
    await tester.pumpAndSettle();
    expect(find.text('Tiền nhà'), findsOneWidget);
    expect(find.text('Phở bò'), findsNothing);

    await tester.tap(_day(6));
    await tester.pumpAndSettle();
    expect(find.text('Ngày này chưa có khoản nào'), findsOneWidget);
  });

  testWidgets('a loan is listed on its day without counting as money spent', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(_day(12));
    await tester.pumpAndSettle();
    expect(find.text('Minh trả nợ bạn'), findsOneWidget);
    // The cell has its number only: no amount, no spending colour.
    expect(
      find.descendant(of: _day(12), matching: find.byType(Text)),
      findsOneWidget,
    );

    await tester.tap(_day(5));
    await tester.pumpAndSettle();
    expect(find.text('Cho Minh vay'), findsOneWidget);
    expect(
      find.descendant(of: _day(5), matching: find.text('-4,6tr')),
      findsOneWidget,
    );
    await tester.tap(find.byType(DebtMoveListItem));
    expect(_tappedDebts, ['loan']);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await _pump(tester, size: const Size(320, 568), scale: 2);
    await tester.tap(_day(5));
    await tester.pumpAndSettle();
    expect(find.text('Thứ Tư').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
