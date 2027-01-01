import 'package:cash_flow/app/app.dart';
import 'package:cash_flow/core/utils/bank_email_parser.dart';
import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:cash_flow/core/utils/location_clusterer.dart';
import 'package:cash_flow/core/utils/natural_transaction_parser.dart';
import 'package:cash_flow/core/utils/reverse_geocoder.dart';
import 'package:cash_flow/core/utils/vietqr_parser.dart';
import 'package:cash_flow/data/repositories/in_memory_budget_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/data/services/learned_category_service.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/data/services/template_service.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/models/tag_item.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/domain/models/transaction_template.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_map_view.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/onboarding/views/permission_checklist_screen.dart';
import 'package:cash_flow/ui/features/onboarding/views/splash_screen.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BankNotificationParser', () {
    test('parses VCB expense notification', () {
      final parsed = BankNotificationParser.parse(
        packageOrSource: 'com.VCB',
        title: 'Vietcombank',
        body: 'TK 0123xxx -65,000 VND luc 12:30. ND: Pho Thin',
      );
      expect(parsed, isNotNull);
      expect(parsed!.bankName, 'Vietcombank');
      expect(parsed.amount, 65000);
      expect(parsed.type, CashEntryType.expense);

      final timoParsed = BankNotificationParser.parse(
        packageOrSource: 'io.lifestyle.plus',
        title: 'Timo',
        body: 'Tai khoan -50,000 VND. ND: Chuyen khoan VietQR',
        requireKnownPackage: true,
      );
      expect(timoParsed, isNotNull);
      expect(timoParsed!.bankName, 'Timo');
      expect(timoParsed.amount, 50000);
      expect(timoParsed.type, CashEntryType.expense);
    });

    test('parses MoMo incoming notification', () {
      final parsed = BankNotificationParser.parse(
        packageOrSource: 'com.mservice.momotransfer',
        title: 'MoMo',
        body: 'Bạn vừa nhận được +150.000đ từ Nguyễn Văn A',
      );
      expect(parsed, isNotNull);
      expect(parsed!.bankName, 'MoMo');
      expect(parsed.amount, 150000);
      expect(parsed.type, CashEntryType.income);
    });

    test('parses MoMo bank transfer incoming with ₫ and Lời nhắn', () {
      final parsed = BankNotificationParser.parse(
        packageOrSource: 'com.mservice.momotransfer',
        title: 'Nhận chuyển khoản từ TRAN XUAN TRUONG',
        body:
            'Số tiền 5.555\u00a0₫ về Túi Thần Tài. Lời nhắn: "Tran Xuan Truong chuyen tien tu Timo".',
      );
      expect(parsed, isNotNull);
      expect(parsed!.bankName, 'MoMo');
      expect(parsed.amount, 5555);
      expect(parsed.type, CashEntryType.income);
      expect(parsed.note, contains('Tran Xuan Truong chuyen tien tu Timo'));
    });

    test('parses BIDV expense with remaining balance', () {
      final parsed = BankNotificationParser.parse(
        packageOrSource: 'com.vnpay.bidv',
        title: 'BIDV',
        body: 'TK 123xxx ghi nợ 250,000 VND. SD: 1,500,000 VND',
      );
      expect(parsed, isNotNull);
      expect(parsed!.bankName, 'BIDV');
      expect(parsed.amount, 250000);
      expect(parsed.balance, 1500000);
      expect(parsed.type, CashEntryType.expense);
    });

    test('filters OTP/promo notifications and non-bank packages when strict', () {
      final otp = BankNotificationParser.parse(
        packageOrSource: 'com.VCB',
        title: 'Vietcombank',
        body: 'Ma OTP 482910 xac thuc giao dich 500,000 VND',
        requireKnownPackage: true,
      );
      expect(otp, isNull);

      final chatMsg = BankNotificationParser.parse(
        packageOrSource: 'com.zing.zalo',
        title: 'Nguyen Van A',
        body: 'Chuyen cho minh +100,000đ nhe',
        requireKnownPackage: true,
      );
      expect(chatMsg, isNull);

      final vcbFood = BankNotificationParser.parse(
        packageOrSource: 'com.mbmobile',
        title: 'MBBank',
        body: 'TK 0909xxx -45,000 VND luc 08:15. ND: Ca phe sang',
        requireKnownPackage: true,
      );
      expect(vcbFood, isNotNull);
      expect(vcbFood!.bankName, 'MB Bank');
      expect(vcbFood.note, 'Ca phe sang');
      expect(vcbFood.suggestedCategory, 'Food');
    });

    test('supportsAutoSync and resolveWalletName match normalized bank names', () {
      expect(BankNotificationParser.supportsAutoSync('Vietcombank'), isTrue);
      expect(BankNotificationParser.supportsAutoSync('MBBank'), isTrue);
      expect(BankNotificationParser.supportsAutoSync('CAKE'), isTrue);
      expect(BankNotificationParser.supportsAutoSync('HSBC'), isTrue);
      expect(BankNotificationParser.supportsAutoSync('SomeUnknownBank'), isFalse);
      expect(BankNotificationParser.supportsAutoSync('Tiền mặt'), isFalse);

      expect(
        BankNotificationParser.resolveWalletName(
          'MB Bank',
          ['Tiền mặt', 'MBBank', 'Vietcombank'],
        ),
        'MBBank',
      );
      expect(
        BankNotificationParser.resolveWalletName(
          'TPBank',
          ['Tiền mặt', 'Vietcombank'],
        ),
        'TPBank',
      );
    });

    test('parses global/foreign banks, English formats, and custom packages', () {
      final revolut = BankNotificationParser.parse(
        packageOrSource: 'com.revolut.revolut',
        title: 'Revolut',
        body: 'You spent \$25.00 at Starbucks Coffee. Balance: \$410.00',
        requireKnownPackage: true,
      );
      expect(revolut, isNotNull);
      expect(revolut!.bankName, 'Revolut');
      expect(revolut.amount, 25);
      expect(revolut.type, CashEntryType.expense);
      expect(revolut.currencyCode, 'USD');
      expect(revolut.suggestedCategory, 'Food');

      final hsbcIn = BankNotificationParser.parse(
        packageOrSource: 'uk.co.hsbc.hsbcukmobilebanking',
        title: 'HSBC',
        body: 'Your account was credited VND 2,500,000 from Payroll',
        requireKnownPackage: true,
      );
      expect(hsbcIn, isNotNull);
      expect(hsbcIn!.bankName, 'HSBC');
      expect(hsbcIn.amount, 2500000);
      expect(hsbcIn.type, CashEntryType.income);

      final custom = BankNotificationParser.parse(
        packageOrSource: 'jp.co.rakuten.bank',
        title: 'Rakuten Bank',
        body: 'Account debited ¥3,200 at Amazon JP',
        requireKnownPackage: true,
        customPackages: const {'jp.co.rakuten.bank': 'Rakuten'},
      );
      expect(custom, isNotNull);
      expect(custom!.bankName, 'Rakuten');
      expect(custom.amount, 3200);
      expect(custom.suggestedCategory, 'Shopping');
    });
  });

  test('spatial indexing groups close points across the date line', () {
    final points = [(0.0, 179.9999), (0.0, -179.9999), (0.0, 179.9)];
    final groups = LocationClusterer.groupNearby(points, (point) => point, radiusKm: 0.1);
    expect(groups.map((group) => group.length), [2, 1]);
    final longitude = LocationClusterer.meanLongitude(groups.first.map((point) => point.$2));
    expect(longitude.abs(), closeTo(180, 0.00001));
  });

  group('HomeWidgetSnapshot', () {
    test('computes today and monthly totals with budget remaining', () {
      final now = DateTime(2026, 12, 8, 12);
      final snap = HomeWidgetSnapshot.fromData(
        now: now,
        entries: [
          CashEntry(
            id: '1',
            title: 'Lunch',
            amount: 50000,
            type: CashEntryType.expense,
            category: 'Food',
            occurredAt: now,
          ),
        ],
        budgets: const [
          BudgetLimit(id: 'b-m', limitAmount: 1000000),
        ],
      );
      expect(snap.todayExpense, 50000);
      expect(snap.todayCount, 1);
      expect(snap.monthExpense, 50000);
      expect(snap.monthlyBudgetRemaining, 950000);
    });
  });

  group('VietQrParser', () {
    test('parses EMVCo VietQR and builds deep link', () {
      const sample =
          '00020101021238570010A00000072701270006970436011301234567890120208QRIBFTTA53037045405750005802VN62190815Thanh toan cafe6304ABCD';
      final parsed = VietQrParser.parse(sample);
      expect(parsed, isNotNull);
      expect(parsed!.bankBin, '970436');
      expect(parsed.bankShortName, 'VCB');
      expect(parsed.accountNumber, '0123456789012');
      expect(parsed.amount, 75000);
      expect(parsed.description, 'Thanh toan cafe');
      expect(
        parsed.buildUniversalDeepLink(appId: 'tcb'),
        contains('dl.vietqr.io/pay'),
      );
      expect(
        SupportedBankApp.resolveForWallet('MoMo')?.supportsVietQrDeepLink,
        isFalse,
      );
      expect(
        SupportedBankApp.resolveForWallet('MoMo')?.scheme,
        'momo://',
      );
      expect(
        SupportedBankApp.resolveForWallet('ZaloPay')?.supportsVietQrDeepLink,
        isFalse,
      );
      expect(
        SupportedBankApp.resolveForWallet('Vietcombank')?.scheme,
        'vietcombankmobile://',
      );
      expect(
        SupportedBankApp.resolveForWallet('VietinBank')?.scheme,
        'vietinbankipay://',
      );
      expect(
        SupportedBankApp.resolveForWallet('MoMo')?.supportsQrImageShare,
        isFalse,
      );
      expect(
        SupportedBankApp.resolveForWallet('ZaloPay')?.supportsQrImageShare,
        isTrue,
      );
    });

    test('renders VietQR payload into PNG image bytes', () async {
      const sample =
          '00020101021238570010A00000072701270006970436011301234567890120208QRIBFTTA53037045405750005802VN62190815Thanh toan cafe6304ABCD';
      final bytes = await VietQrImageGenerator.toPngBytes(sample, size: 128);
      expect(bytes, isNotNull);
      expect(bytes!.length, greaterThan(100));
      // PNG signature: 89 50 4E 47
      expect(bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);
    });
  });

  group('LocationClusterer & TransactionsViewModel', () {
    test('clusters nearby seed entries and filters by photo', () async {
      final repo = InMemoryCashEntryRepository(
        storage: LocalCashStorageService(),
      );
      final vm = TransactionsViewModel(repository: repo);
      addTearDown(vm.dispose);

      await vm.load();
      // seed-1 and seed-2 are both in District 1 (~0.2km apart); seed-3 is in Tan Binh.
      expect(vm.state.clusters, hasLength(2));

      vm.updateFilter(const TransactionFilter(onlyWithPhotos: true));
      expect(vm.state.filteredEntries, hasLength(2));

      vm.updateFilter(
        const TransactionFilter(selectedYear: 2026, selectedMonth: 12),
      );
      expect(vm.state.filteredEntries, hasLength(3));

      vm.updateFilter(
        const TransactionFilter(selectedYear: 2026, selectedMonth: 8),
      );
      expect(vm.state.filteredEntries, isEmpty);
    });

    test('clusters entries within 100m and computes net income minus expense',
        () {
      final now = DateTime(2026, 12, 11, 10);
      final entries = [
        CashEntry(
          id: 'e1',
          title: 'Thu',
          amount: 500000,
          type: CashEntryType.income,
          category: 'Salary',
          occurredAt: now,
          latitude: 10.7769,
          longitude: 106.7009,
        ),
        CashEntry(
          id: 'e2',
          title: 'Chi gần',
          amount: 150000,
          type: CashEntryType.expense,
          category: 'Food',
          occurredAt: now,
          latitude: 10.7773, // ~45m away
          longitude: 106.7011,
        ),
        CashEntry(
          id: 'e3',
          title: 'Chi xa',
          amount: 80000,
          type: CashEntryType.expense,
          category: 'Transport',
          occurredAt: now,
          latitude: 10.7850, // >900m away
          longitude: 106.7009,
        ),
      ];

      final clusters = LocationClusterer.cluster(entries, radiusKm: 0.1);
      expect(clusters, hasLength(2));
      expect(clusters.first.count, 2);
      expect(clusters.first.netAmount, 350000);
      expect(clusters.last.count, 1);
      expect(clusters.last.netAmount, -80000);
    });

    test('ReverseGeocoder formats Nominatim address and falls back to coords',
        () {
      final formatted = ReverseGeocoder.formatNominatimResponse(
        {
          'address': {
            'house_number': '12',
            'road': 'Lê Lợi',
            'suburb': 'Phường Phú Hội',
            'city': 'Huế',
          },
        },
        16.4637,
        107.5909,
      );
      expect(formatted, '12 Lê Lợi, Phường Phú Hội, Huế');

      final fallback = ReverseGeocoder.formatNominatimResponse(
        {},
        16.46371,
        107.59092,
      );
      expect(fallback, '16.46371, 107.59092');
    });
  });

  group('BudgetLimit', () {
    test('computes safe, warning, and exceeded statuses', () {
      const budget = BudgetLimit(
        id: 'b1',
        category: 'Food',
        limitAmount: 1000000,
      );
      expect(budget.statusFor(500000), BudgetStatus.safe);
      expect(budget.statusFor(800000), BudgetStatus.warning);
      expect(budget.statusFor(1000000), BudgetStatus.exceeded);
    });
  });

  group('VndThousandsInputFormatter', () {
    test('formats digits with comma thousands separator and parses cleanly', () {
      const formatter = VndThousandsInputFormatter();
      final result = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '100000'),
      );
      expect(result.text, '100,000');
      expect(CurrencyFormatter.parseVnd(result.text), 100000);
    });
  });

  group('InMemoryCategoryTagRepository CRUD', () {
    test('creates, updates, and deletes categories and tags', () async {
      final repo = InMemoryCategoryTagRepository();
      addTearDown(repo.dispose);

      final initialCatCount = repo.currentCategories.length;
      const newCat = CategoryItem(
        id: 'cat-test',
        key: 'Cafe',
        name: 'Cà phê',
        iconKey: 'coffee',
        colorValue: 0xFFD97706,
      );
      await repo.addCategory(newCat);
      expect(repo.currentCategories, hasLength(initialCatCount + 1));

      await repo.updateCategory(newCat.copyWith(name: 'Trà sữa'));
      expect(
        repo.currentCategories.firstWhere((c) => c.id == 'cat-test').name,
        'Trà sữa',
      );

      await repo.deleteCategory('cat-test');
      expect(repo.currentCategories, hasLength(initialCatCount));

      final initialTagCount = repo.currentTags.length;
      const newTag = TagItem(id: 'tag-test', name: 'du lịch', iconKey: 'plane');
      await repo.addTag(newTag);
      expect(repo.currentTags, hasLength(initialTagCount + 1));

      await repo.updateTag(newTag.copyWith(name: 'nghỉ dưỡng'));
      expect(
        repo.currentTags.firstWhere((t) => t.id == 'tag-test').name,
        'nghỉ dưỡng',
      );

      await repo.deleteTag('tag-test');
      expect(repo.currentTags, hasLength(initialTagCount));
    });
  });

  group('MainShellScreen navigation', () {
    testWidgets('switches across 4 tabs and transaction modes', (tester) async {
      final now = DateTime.now();
      await tester.pumpWidget(const CashFlowApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Giao dịch'));
      await tester.pumpAndSettle();
      expect(find.text('Theo ngày'), findsOneWidget);

      await tester.tap(find.text('Lịch'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Tháng ${now.month}/${now.year}'),
        findsOneWidget,
      );

      await tester.tap(find.byTooltip('Bản đồ chi tiêu'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bấm ghim để xem'), findsOneWidget);
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Thống kê'));
      await tester.pumpAndSettle();
      expect(find.text('Tất cả ví'), findsOneWidget);
      expect(find.text('Chi tiêu theo danh mục'), findsOneWidget);

      await tester.tap(find.text('Cài đặt'));
      await tester.pumpAndSettle();
      expect(find.text('Ví của tôi'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Bảo mật & Quyền riêng tư'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Bảo mật & Quyền riêng tư'), findsOneWidget);

      await tester.tap(find.text('Tổng quan'));
      await tester.pumpAndSettle();
      expect(find.text('Số dư ròng'), findsOneWidget);
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));

    testWidgets('BudgetManagerScreen and Category limit CRUD persist and display', (
      tester,
    ) async {
      await tester.pumpWidget(const CashFlowApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cài đặt'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Quản lý hạn mức'));
      await tester.pumpAndSettle();
      expect(find.text('Tổng chi tháng'), findsOneWidget);

      await tester.tap(find.byTooltip('Thêm hạn mức'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '4500000');
      await tester.tap(find.text('Lưu hạn mức'));
      await tester.pumpAndSettle();
      expect(find.textContaining('4.500.000'), findsOneWidget);

      // Navigate back and open Quản lý danh mục
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quản lý danh mục'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.add_rounded).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Cà phê');
      await tester.enterText(find.byType(TextField).last, '600000');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();

      expect(find.text('Cà phê'), findsOneWidget);
      expect(find.textContaining('600.000'), findsOneWidget);
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
  });

  group('SettingsViewModel & updateEntry', () {
    test('computes wallet balances, exports CSV, and updates entry', () async {
      final repo = InMemoryCashEntryRepository(
        storage: LocalCashStorageService(),
      );
      final settingsVm = SettingsViewModel(repository: repo);
      final txVm = TransactionsViewModel(repository: repo);
      addTearDown(settingsVm.dispose);
      addTearDown(txVm.dispose);

      await settingsVm.load();
      expect(settingsVm.state.walletBalances['Vietcombank'], 25000000);
      expect(settingsVm.state.walletBalances['Techcombank'], -7500000);
      expect(settingsVm.state.walletBalances['MoMo'], -1250000);
      final csv = settingsVm.state.exportCsv();
      expect(csv, contains('Monthly Salary'));
      expect(csv, contains('maps_url'));
      expect(csv, contains('photo_paths'));
      expect(csv, contains('photos_base64'));
      expect(csv, contains('tags'));
      expect(csv, contains('source'));

      final richState = SettingsState(
        entries: [
          CashEntry(
            id: 'csv-1',
            title: 'Cà phê, bánh "ngọt"',
            amount: 45000,
            type: CashEntryType.expense,
            category: 'Food',
            occurredAt: DateTime(2026, 12, 14, 9, 30),
            locationName: 'Quận 1, TP.HCM',
            latitude: 10.7769,
            longitude: 106.7009,
            photoPaths: const ['/tmp/a.jpg', '/tmp/b.jpg'],
            tags: const ['sáng', 'cafe'],
            source: CashEntrySource.vietQr,
            isPending: true,
            note: 'Ghi chú, có dấu phẩy',
          ),
        ],
      );
      final richCsv = richState.exportCsv();
      expect(richCsv, contains('"Cà phê, bánh ""ngọt"""'));
      expect(richCsv, contains('https://maps.google.com/?q=10.7769,106.7009'));
      expect(richCsv, contains('2,/tmp/a.jpg;/tmp/b.jpg'));
      expect(richCsv, contains('vietQr,true'));
      expect(richCsv, contains('sáng;cafe'));

      await txVm.load();
      final updated = txVm.state.allEntries.first.copyWith(amount: 26000000);
      await txVm.updateEntry(updated);
      await settingsVm.load();
      expect(settingsVm.state.walletBalances['Vietcombank'], 26000000);

      // Round-trip export -> import with Base64 photo restoration & dedup
      final tempDir = Directory.systemTemp.createTempSync('cf_csv_test_');
      addTearDown(() => tempDir.deleteSync(recursive: true));
      final srcPhoto = File('${tempDir.path}/receipt.png')
        ..writeAsBytesSync([137, 80, 78, 71, 1, 2, 3, 4]);
      final exportState = SettingsState(
        entries: [
          CashEntry(
            id: 'rt-1',
            title: 'Ăn trưa, "Bún chả"',
            amount: 55000,
            type: CashEntryType.expense,
            category: 'Food',
            occurredAt: DateTime(2026, 12, 14, 12, 15),
            locationName: 'Hoàn Kiếm, Hà Nội',
            latitude: 21.0285,
            longitude: 105.8542,
            photoPaths: [srcPhoto.path],
            tags: const ['trưa', 'quán quen'],
            source: CashEntrySource.manual,
            note: 'Có nước\nmiễn phí',
          ),
        ],
      );
      final exported = exportState.exportCsv();
      expect(exported, contains('png:'));

      final restoreDir = '${tempDir.path}/restored';
      final importRes = await settingsVm.importCsv(
        exported,
        photoOutputDir: restoreDir,
      );
      expect(importRes.imported, 1);
      expect(importRes.skipped, 0);

      final restored = settingsVm.state.entries.firstWhere(
        (e) => e.id == 'rt-1',
      );
      expect(restored.title, 'Ăn trưa, "Bún chả"');
      expect(restored.latitude, 21.0285);
      expect(restored.longitude, 105.8542);
      expect(restored.locationName, 'Hoàn Kiếm, Hà Nội');
      expect(restored.tags, ['trưa', 'quán quen']);
      expect(restored.note, 'Có nước\nmiễn phí');
      expect(restored.photoPaths.length, 1);
      expect(File(restored.photoPaths.first).existsSync(), isTrue);
      expect(
        File(restored.photoPaths.first).readAsBytesSync(),
        [137, 80, 78, 71, 1, 2, 3, 4],
      );

      final dupRes = await settingsVm.importCsv(
        exported,
        photoOutputDir: restoreDir,
      );
      expect(dupRes.imported, 0);
      expect(dupRes.skipped, 1);
    });
  });

  group('Small-screen 320x568 & 2.0x textScale stress test', () {
    testWidgets('renders all 5 tabs and views with zero overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2.0),
          ),
          child: CashFlowApp(),
        ),
      );
      await tester.pumpAndSettle();

      for (final tab in ['Giao dịch', 'Lịch', 'Thống kê', 'Cài đặt']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Overflow on tab $tab');
      }
    }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
  });

  group('Pending QR transaction flow', () {
    test('creates pending QR entry and completes it with media', () async {
      final repo = InMemoryCashEntryRepository(
        storage: LocalCashStorageService(),
      );
      final budgetRepo = InMemoryBudgetRepository();
      final vm = AutoSyncViewModel(
        repository: repo,
        budgetRepository: budgetRepo,
      );
      addTearDown(vm.dispose);

      final pending = await vm.createPendingQrEntry(
        title: 'Chuyển khoản VCB',
        amount: 0,
        walletName: 'Timo',
        note: 'Chờ xác nhận · VCB 0000008400',
      );
      expect(pending.isPending, isTrue);

      final afterCreateRes = await repo.fetchEntries();
      final afterCreate = afterCreateRes.when(
        ok: (v) => v,
        err: (_) => <CashEntry>[],
      );
      final createdItem = afterCreate.firstWhere((e) => e.id == pending.id);
      expect(createdItem.isPending, isTrue);

      await vm.completePendingQrEntry(
        pending,
        amount: 120000,
        type: CashEntryType.expense,
        mediaPaths: const ['/tmp/receipt.jpg'],
      );

      final afterCompleteRes = await repo.fetchEntries();
      final afterComplete = afterCompleteRes.when(
        ok: (v) => v,
        err: (_) => <CashEntry>[],
      );
      final completedItem = afterComplete.firstWhere((e) => e.id == pending.id);
      expect(completedItem.isPending, isFalse);
      expect(completedItem.amount, 120000);
      expect(completedItem.photoPaths, ['/tmp/receipt.jpg']);
    });
  });

  group('BankEmailParser', () {
    test('parses Timo outgoing and MoMo incoming HTML emails', () {
      final timoMail = RawBankEmail(
        uid: '101',
        from: 'Timo <no-reply@timo.vn>',
        subject: '=?UTF-8?B?VGjDtG5nIGLDoW8gZ2lhbyBk4buLY2ggVGltbw==?=',
        body:
            '<html><body><p>Bạn vừa chuyển tiền thành công số tiền <b>250.000 VND</b> tới VCB.</p></body></html>',
        receivedAt: DateTime(2026, 12, 12, 7, 30),
      );
      final parsedTimo = BankEmailParser.parse(timoMail);
      expect(parsedTimo, isNotNull);
      expect(parsedTimo!.bankName, 'Timo');
      expect(parsedTimo.amount, 250000);
      expect(parsedTimo.type, CashEntryType.expense);

      final momoMail = RawBankEmail(
        uid: '102',
        from: 'MoMo <no-reply@momo.vn>',
        subject: 'Bạn vừa nhận được tiền từ Nguyễn Văn A',
        body: 'Bạn vừa nhận được +150.000đ vào ví MoMo.',
        receivedAt: DateTime(2026, 12, 12, 7, 35),
      );
      final parsedMomo = BankEmailParser.parse(momoMail);
      expect(parsedMomo, isNotNull);
      expect(parsedMomo!.bankName, 'MoMo');
      expect(parsedMomo.amount, 150000);
      expect(parsedMomo.type, CashEntryType.income);
    });

    test('ignores non-transaction OTP emails', () {
      final otpMail = RawBankEmail(
        uid: '103',
        from: 'no-reply@timo.vn',
        subject: 'Mã xác thực OTP Timo',
        body: 'Mã OTP của bạn là 123456. Không chia sẻ cho ai.',
        receivedAt: DateTime(2026, 12, 12, 7, 40),
      );
      expect(BankEmailParser.parse(otpMail), isNull);
    });

    test('parses Gmail app push notification from com.google.android.gm', () {
      final parsed = BankNotificationParser.parse(
        packageOrSource: 'com.google.android.gm',
        title: 'Timo · Thông báo biến động số dư',
        body: 'Tài khoản vừa nhận được +300,000 VND',
        requireKnownPackage: true,
      );
      expect(parsed, isNotNull);
      expect(parsed!.bankName, 'Timo');
      expect(parsed.amount, 300000);
      expect(parsed.type, CashEntryType.income);
    });

    test('deduplicates same transaction across bank push, Gmail push, and IMAP',
        () async {
      final repo = InMemoryCashEntryRepository(
        storage: LocalCashStorageService(),
      );
      final vm = AutoSyncViewModel(
        repository: repo,
        budgetRepository: InMemoryBudgetRepository(),
      );
      addTearDown(vm.dispose);

      final beforeCount = (await repo.fetchEntries())
          .when(ok: (v) => v.length, err: (_) => 0);

      final baseTime = DateTime(2026, 12, 12, 8, 0, 0);
      const tx = ParsedBankTransaction(
        bankName: 'Timo',
        amount: 250000,
        type: CashEntryType.expense,
        rawMessage: 'Chuyen khoan 250,000 VND Ref FIXTURE001',
      );

      final first = await vm.recordParsedTransaction(
        tx,
        source: CashEntrySource.bankNotification,
        occurredAt: baseTime,
      );
      expect(first.wasDuplicate, isFalse);

      // Gmail push arrives 10s later for the exact same transaction
      final second = await vm.recordParsedTransaction(
        tx,
        source: CashEntrySource.bankNotification,
        occurredAt: baseTime.add(const Duration(seconds: 10)),
      );
      expect(second.wasDuplicate, isTrue);

      // IMAP / OAuth email synced 3 minutes later for the exact same transaction
      final third = await vm.recordParsedTransaction(
        tx,
        source: CashEntrySource.gmail,
        occurredAt: baseTime.add(const Duration(minutes: 3)),
      );
      expect(third.wasDuplicate, isTrue);

      // A genuine separate transaction 30 minutes later is NOT a duplicate
      final fourth = await vm.recordParsedTransaction(
        const ParsedBankTransaction(
          bankName: 'Timo', amount: 250000,
          type: CashEntryType.expense, rawMessage: 'Chuyen khoan 250,000 VND Ref FIXTURE002',
        ),
        source: CashEntrySource.gmail,
        occurredAt: baseTime.add(const Duration(minutes: 30)),
      );
      expect(fourth.wasDuplicate, isFalse);

      final afterCount = (await repo.fetchEntries())
          .when(ok: (v) => v.length, err: (_) => 0);
      expect(afterCount, beforeCount + 2);

      // Two separate VCB +5,000 VND notifications 3 minutes apart with
      // different Ref IDs / balances must both be recorded (not deduplicated),
      // and must preserve the exact transaction timestamps parsed from text.
      final vcb1 = BankNotificationParser.parse(
        packageOrSource: 'com.VCB',
        title: 'Thông báo VCB',
        body:
            'Số dư TK VCB 0000008400 +5,000 VND lúc 12-12-2026 10:16:56. Số dư 193,528 VND. Ref 6346FIXTURE00001',
      )!;
      final vcb2 = BankNotificationParser.parse(
        packageOrSource: 'com.VCB',
        title: 'Thông báo VCB',
        body:
            'Số dư TK VCB 0000008400 +5,000 VND lúc 12-12-2026 10:19:47. Số dư 198,528 VND. Ref 6346FIXTURE00002',
      )!;
      final r1 = await vm.recordParsedTransaction(
        vcb1,
        source: CashEntrySource.bankNotification,
        occurredAt: baseTime,
      );
      final r2 = await vm.recordParsedTransaction(
        vcb2,
        source: CashEntrySource.bankNotification,
        occurredAt: baseTime.add(const Duration(minutes: 3)),
      );
      expect(r1.wasDuplicate, isFalse);
      expect(r2.wasDuplicate, isFalse);
      expect(r1.entry.occurredAt, DateTime.parse('2026-12-12T10:16:56+07:00').toLocal());
      expect(r2.entry.occurredAt, DateTime.parse('2026-12-12T10:19:47+07:00').toLocal());
    });

    test('triggers local notification once per non-duplicate transaction',
        () async {
      final sent = <({String title, String body})>[];
      final fakeBridge = _FakeNotificationBridge(
        onNotify: (t, b) => sent.add((title: t, body: b)),
      );
      final repo = InMemoryCashEntryRepository(
        storage: LocalCashStorageService(),
      );
      final vm = AutoSyncViewModel(
        repository: repo,
        budgetRepository: InMemoryBudgetRepository(),
        notificationBridge: fakeBridge,
      );
      addTearDown(vm.dispose);

      const tx = ParsedBankTransaction(
        bankName: 'MoMo',
        amount: 95000,
        type: CashEntryType.income,
        rawMessage: 'Nhan +95,000d Ref MOMOTEST01',
      );
      final t0 = DateTime(2026, 12, 12, 9, 0);
      await vm.recordParsedTransaction(
        tx,
        source: CashEntrySource.gmail,
        occurredAt: t0,
      );
      await vm.recordParsedTransaction(
        tx,
        source: CashEntrySource.bankNotification,
        occurredAt: t0.add(const Duration(seconds: 20)),
      );

      expect(sent, hasLength(1));
      expect(sent.first.title, contains('CashFlow'));
      expect(sent.first.title, contains('+95.000'));
      expect(sent.first.body, contains('MoMo'));
    });

    testWidgets('Permission review can close without changing permissions',
        (tester) async {
      var continued = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PermissionChecklistScreen(
            initialSnapshot: const PermissionChecklistSnapshot(
              notificationAccess: true,
              postNotification: false,
              location: true,
              camera: false,
            ),
            onContinue: () => continued++,
          ),
        ),
      );
      expect(find.text('2/4'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Đã cấp 2/4 quyền · Chạm từng mục để bật'),
        100,
      );
      expect(
        find.text('Đã cấp 2/4 quyền · Chạm từng mục để bật'),
        findsOneWidget,
      );
      expect(find.text('Đóng'), findsOneWidget);
      expect(find.text('Hoàn thành'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: PermissionChecklistScreen(
            initialSnapshot: const PermissionChecklistSnapshot(
              notificationAccess: true,
              postNotification: true,
              location: true,
              camera: true,
            ),
            onContinue: () => continued++,
          ),
        ),
      );
      await tester.scrollUntilVisible(find.text('4/4'), -100);
      expect(find.text('4/4'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Đã cấp đủ 4 quyền'), 100);
      expect(find.text('Đã cấp đủ 4 quyền'), findsOneWidget);
      expect(find.text('Hoàn thành'), findsOneWidget);
      await tester.tap(find.text('Hoàn thành'));
      expect(continued, 1);
    });

    testWidgets('CashFlowSplashScreen animates and invokes onFinished',
        (tester) async {
      var finished = false;
      await tester.pumpWidget(
        MaterialApp(
          home: CashFlowSplashScreen(
            duration: const Duration(milliseconds: 300),
            onFinished: () => finished = true,
          ),
        ),
      );
      expect(find.text('CashFlow'), findsOneWidget);
      expect(find.text('Quản lý thu chi & ví thông minh'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      expect(finished, isTrue);
    });

    test('TransactionFilter matches custom date range and amount range', () {
      final filter = TransactionFilter(
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2026, 12, 12),
        minAmount: 10000,
        maxAmount: 100000,
      );
      final inside = CashEntry(
        id: '1',
        title: 'Cafe',
        amount: 45000,
        type: CashEntryType.expense,
        category: 'Food',
        occurredAt: DateTime(2026, 12, 12, 23, 30),
        walletName: 'Tiền mặt',
      );
      final outOfDate = inside.copyWith(occurredAt: DateTime(2026, 12, 13, 8));
      final outOfAmount = inside.copyWith(amount: 150000);
      expect(filter.matches(inside), isTrue);
      expect(filter.matches(outOfDate), isFalse);
      expect(filter.matches(outOfAmount), isFalse);
      expect(filter.activeCount, 2);
    });

    test('LearnedCategoryService learns manual category and suggests on match',
        () async {
      final service = LearnedCategoryService();
      await service.learn(
        title: 'TRAN XUAN TRUONG',
        note: 'Highlands Coffee',
        category: 'Food',
      );
      expect(
        service.suggestCategory(
          title: 'Highlands Coffee',
          raw: 'Thanh toan Highlands Coffee Q1',
        ),
        'Food',
      );
      expect(
        service.suggestCategory(
          title: 'Thông báo',
          raw: 'Nhan chuyen khoan tu TRAN XUAN TRUONG',
        ),
        'Food',
      );
    });

    test('CurrencyFormatter.evaluateExpression computes calculator math', () {
      expect(CurrencyFormatter.evaluateExpression('45000+15000×2'), 75000);
      expect(CurrencyFormatter.evaluateExpression('100000÷2-10000'), 40000);
      expect(
        CurrencyFormatter.formatExpression('1000000+50000'),
        '1.000.000+50.000',
      );
      expect(CurrencyFormatter.formatExpression('177777777'), '177.777.777');
    });

    test('NaturalTransactionParser extracts title, amount, wallet, category', () {
      final lunch = NaturalTransactionParser.parse(
        'ăn trưa 45k tiền mặt',
        availableWallets: const ['Tiền mặt', 'MoMo', 'Vietcombank'],
      );
      expect(lunch.amount, 45000);
      expect(lunch.type, CashEntryType.expense);
      expect(lunch.category, 'Food');
      expect(lunch.walletName, 'Tiền mặt');
      expect(lunch.title, 'Ăn trưa');

      final salary = NaturalTransactionParser.parse(
        'nhận lương 15tr vcb',
        availableWallets: const ['Tiền mặt', 'Vietcombank'],
      );
      expect(salary.amount, 15000000);
      expect(salary.type, CashEntryType.income);
      expect(salary.category, 'Salary');
      expect(salary.walletName, 'Vietcombank');
    });

    test('TemplateService.applyDueRecurring creates due entries once', () async {
      final repo = InMemoryCashEntryRepository(
        storage: LocalCashStorageService(),
      );
      final service = TemplateService();
      await service.saveTemplate(
        TransactionTemplate(
          id: 'tpl-rent',
          title: 'Tiền nhà',
          amount: 3500000,
          type: CashEntryType.expense,
          category: 'Housing',
          walletName: 'Vietcombank',
          isRecurring: true,
          frequency: RecurringFrequency.monthly,
          nextRunAt: DateTime(2026, 12, 1, 8, 0),
        ),
      );
      final created = await service.applyDueRecurring(
        repo,
        now: DateTime(2026, 12, 13, 12, 0),
      );
      expect(created, 1);
      final entries = (await repo.fetchEntries()).when(
        ok: (list) => list,
        err: (_) => const <CashEntry>[],
      );
      expect(entries.any((e) => e.title == 'Tiền nhà' && e.amount == 3500000), isTrue);
      expect(service.templates.first.nextRunAt, DateTime(2027, 1, 1, 8, 0));
    });

    test('TransactionTemplate.nextAfter handles weekly and end-of-month clamping', () {
      const weekly = TransactionTemplate(
        id: 'w1',
        title: 'Cafe',
        amount: 45000,
        type: CashEntryType.expense,
        category: 'Food',
        walletName: 'Tiền mặt',
        isRecurring: true,
        frequency: RecurringFrequency.weekly,
        weekday: DateTime.monday,
        hour: 9,
        minute: 30,
      );
      // From Sunday 2026-12-13 -> next Monday 2026-12-14 09:30
      expect(
        weekly.nextAfter(DateTime(2026, 12, 13, 13, 0)),
        DateTime(2026, 12, 14, 9, 30),
      );

      const monthEnd = TransactionTemplate(
        id: 'm31',
        title: 'Lương',
        amount: 10000000,
        type: CashEntryType.income,
        category: 'Salary',
        walletName: 'Vietcombank',
        isRecurring: true,
        frequency: RecurringFrequency.monthly,
        dayOfMonth: 31,
        hour: 8,
        minute: 0,
      );
      // From Jan 31 -> Feb 28 (non-leap 2026), not March 3
      expect(
        monthEnd.nextAfter(DateTime(2026, 1, 31, 9, 0)),
        DateTime(2026, 2, 28, 8, 0),
      );
    });

    test('CashFlowGeoBounds.contains filters coordinates inside viewport', () {
      const bounds = CashFlowGeoBounds(
        south: 16.44,
        north: 16.47,
        west: 107.58,
        east: 107.61,
      );
      expect(bounds.contains(16.4530, 107.5985), isTrue);
      expect(bounds.contains(16.5000, 107.5985), isFalse);
      expect(bounds.contains(16.4530, 107.6500), isFalse);
    });
  });
}

class _FakeNotificationBridge extends BankNotificationBridge {
  _FakeNotificationBridge({required this.onNotify});

  final void Function(String title, String body) onNotify;

  @override
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? entryId,
  }) async {
    onNotify(title, body);
  }
}
