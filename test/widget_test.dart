import 'package:cash_flow/app/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CashFlowApp renders Vietnamese dashboard and opens add sheet', (
    tester,
  ) async {
    await tester.pumpWidget(const CashFlowApp());
    await tester.pumpAndSettle();

    expect(find.text('CashFlow'), findsOneWidget);
    expect(find.text('Số dư ròng'), findsOneWidget);
    expect(find.text('Thu tháng này'), findsOneWidget);
    expect(find.text('Chi tháng này'), findsOneWidget);

    await tester.tap(find.text('Ghi thu/chi'));
    await tester.pumpAndSettle();

    expect(find.text('Thêm giao dịch chi tiết'), findsOneWidget);
  });
}
