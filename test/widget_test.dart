import 'package:cash_flow/app/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

    await tester.tap(find.byTooltip('Thêm'));
    await tester.pumpAndSettle();

    expect(find.text('Thủ công'), findsOneWidget);
    expect(find.text('Quét QR'), findsOneWidget);

    await tester.tap(find.text('Thủ công'));
    await tester.pumpAndSettle();

    expect(find.text('Thêm giao dịch chi tiết'), findsOneWidget);
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

  testWidgets(
    'Android requires all permissions and rechecks on resume and entry',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      const notifications = MethodChannel('com.xtsoft.cashflow/notifications');
      const location = MethodChannel('flutter.baseflow.com/geolocator');
      var hasCamera = false;
      var hasNotificationAccess = false;
      var listenerSettingsOpened = false;
      messenger.setMockMethodCallHandler(notifications, (call) async {
        return switch (call.method) {
          'isPermissionGranted' => hasNotificationAccess,
          'isPostNotificationGranted' => true,
          'isCameraPermissionGranted' => hasCamera,
          'openNotificationSettings' => listenerSettingsOpened = true,
          'requestCameraPermission' => hasCamera = true,
          _ => null,
        };
      });
      messenger.setMockMethodCallHandler(location, (call) async {
        return call.method == 'checkPermission' ? 2 : null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(notifications, null);
        messenger.setMockMethodCallHandler(location, null);
      });

      await tester.pumpWidget(const CashFlowApp());
      await tester.pumpAndSettle();
      expect(find.text('Thiết lập quyền CashFlow'), findsOneWidget);
      expect(find.text('2/4'), findsOneWidget);
      expect(find.text('Bỏ qua'), findsNothing);
      expect(find.text('Số dư ròng'), findsNothing);
      final continueButton = find.widgetWithText(FilledButton, 'Vào CashFlow');
      expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);

      await tester.tap(find.text('Đọc thông báo ngân hàng'));
      await tester.pumpAndSettle();
      expect(listenerSettingsOpened, isTrue);
      hasNotificationAccess = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('3/4'), findsOneWidget);
      expect(tester.widget<FilledButton>(continueButton).onPressed, isNull);

      await tester.tap(find.text('Camera quét VietQR'));
      await tester.pumpAndSettle();
      expect(find.text('4/4'), findsOneWidget);
      expect(tester.widget<FilledButton>(continueButton).onPressed, isNotNull);

      hasCamera = false;
      await tester.tap(continueButton);
      await tester.pumpAndSettle();
      expect(find.text('3/4'), findsOneWidget);
      expect(find.text('Số dư ròng'), findsNothing);

      await tester.tap(find.text('Camera quét VietQR'));
      await tester.pumpAndSettle();
      await tester.tap(continueButton);
      await tester.pumpAndSettle();
      expect(find.text('Số dư ròng'), findsOneWidget);
      expect(find.text('Thiết lập quyền CashFlow'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const CashFlowApp());
      await tester.pumpAndSettle();
      expect(find.text('Số dư ròng'), findsOneWidget);
      expect(find.text('Thiết lập quyền CashFlow'), findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.android}),
  );
}
