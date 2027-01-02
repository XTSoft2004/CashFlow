import 'package:cash_flow/app/app.dart';
import 'package:cash_flow/core/utils/natural_transaction_parser.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('amounts are read the way people and recognizers say them', () {
    const spoken = {
      'ăn trưa 45k tiền mặt': 45000,
      'ăn trưa 45 nghìn đồng': 45000,
      'ăn trưa 45.000 đồng': 45000,
      'cà phê 45.000đ momo': 45000,
      'cà phê 45000': 45000,
      'tiền nhà 1.500.000 đồng': 1500000,
      'tiền nhà 4,500,000': 4500000,
      'tiền nhà 1,5 triệu': 1500000,
      'tiền nhà 2 triệu rưỡi': 2500000,
      'tiền nhà 1 triệu 2': 1200000,
      'tiền nhà 1tr25': 1250000,
      'tiền nhà 2 triệu 500 nghìn': 2500000,
      'tiền nhà 2 triệu 50 nghìn đồng': 2050000,
      'tiền nhà 3 triệu': 3000000,
      'ăn 2 bát phở 100.000': 100000,
      'đổ xăng': null,
    };
    for (final MapEntry(key: text, value: amount) in spoken.entries) {
      expect(NaturalTransactionParser.parse(text).amount, amount, reason: text);
    }
  });

  test('the amount and currency word leave the title', () {
    String title(String text) => NaturalTransactionParser.parse(text).title;
    expect(title('Ăn trưa 45 nghìn đồng tiền mặt'), 'Ăn trưa');
    expect(title('tiền nhà 2 triệu rưỡi'), 'Tiền nhà');
  });

  for (final (name, answer) in [
    ('fills the form', 'ăn trưa 45.000 đồng momo'),
    ('backing out opens nothing', null),
    ('a device without speech input says so', 'missing'),
  ]) {
    testWidgets('voice button: $name', (tester) async {
      const channel = MethodChannel('com.xtsoft.cashflow/notifications');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method != 'startVoiceInput') return null;
        if (answer == 'missing') {
          throw PlatformException(code: 'voice_unavailable');
        }
        return answer;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(const CashFlowApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Thêm'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Nhập bằng giọng nói'));
      await tester.tap(find.text('Nhập bằng giọng nói'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.text('Máy này chưa có nhập giọng nói'),
        answer == 'missing' ? findsOneWidget : findsNothing,
      );
      await tester.pumpAndSettle(const Duration(seconds: 3));
      final form = find.text('Thêm giao dịch chi tiết');
      if (answer == 'ăn trưa 45.000 đồng momo') {
        expect(form, findsOneWidget);
        final fields = tester
            .widgetList<EditableText>(find.byType(EditableText))
            .map((f) => f.controller.text);
        expect(fields, contains('Ăn trưa'));
        expect(fields.any((t) => t.replaceAll(RegExp('[.,]'), '') == '45000'),
            isTrue);
      } else {
        expect(form, findsNothing);
      }
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
  }
}
