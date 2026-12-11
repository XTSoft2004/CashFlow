import 'package:cash_flow/app/app.dart';
import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:cash_flow/core/utils/vietqr_parser.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/models/budget_limit.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/models/tag_item.dart';
import 'package:cash_flow/domain/models/transaction_filter.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/transactions/view_models/transactions_view_model.dart';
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
      await tester.pumpWidget(const CashFlowApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Giao dịch'));
      await tester.pumpAndSettle();
      expect(find.text('Theo ngày'), findsOneWidget);

      await tester.tap(find.text('Lịch'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tháng 12/2026'), findsOneWidget);

      await tester.tap(find.text('Bản đồ'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bấm chấm để xem'), findsOneWidget);

      await tester.tap(find.text('Thống kê'));
      await tester.pumpAndSettle();
      expect(find.text('Tất cả ví'), findsOneWidget);
      expect(find.text('Tỷ trọng chi tiêu theo danh mục'), findsOneWidget);

      await tester.tap(find.text('Cài đặt'));
      await tester.pumpAndSettle();
      expect(find.text('Ví của tôi'), findsOneWidget);
      expect(find.text('Giao diện'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Bảo mật & Quyền riêng tư'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Bảo mật & Quyền riêng tư'), findsOneWidget);

      await tester.tap(find.text('Tổng quan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quét VietQR'));
      await tester.pumpAndSettle();
      expect(find.text('Quét QR & Chuyển'), findsOneWidget);
    });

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
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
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
    });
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
      expect(settingsVm.state.exportCsv(), contains('Monthly Salary'));

      await txVm.load();
      final updated = txVm.state.allEntries.first.copyWith(amount: 26000000);
      await txVm.updateEntry(updated);
      await settingsVm.load();
      expect(settingsVm.state.walletBalances['Vietcombank'], 26000000);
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

      for (final tab in ['Giao dịch', 'Lịch', 'Bản đồ', 'Thống kê', 'Cài đặt']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}
