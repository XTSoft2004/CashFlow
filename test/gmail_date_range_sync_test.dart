import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/utils/bank_email_parser.dart';
import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:cash_flow/data/repositories/in_memory_budget_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_cash_entry_repository.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/data/services/google_gmail_api_service.dart';
import 'package:cash_flow/data/services/imap_email_sync_service.dart';
import 'package:cash_flow/data/services/local_cash_storage_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/auto_sync/views/widgets/wallet_sync_date_range_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNotificationBridge extends BankNotificationBridge {
  @override
  Future<void> updateHomeWidgets(HomeWidgetSnapshot snapshot) async {}
}

class _ImapFetchCall {
  _ImapFetchCall({
    required this.email,
    required this.dateRange,
    required this.syncedUids,
  });

  final String email;
  final SyncDateRange? dateRange;
  final Set<String> syncedUids;
}

class _FakeImapEmailSyncService extends ImapEmailSyncService {
  final Map<String, ImapSyncConfig> storedConfigs = {};
  final List<_ImapFetchCall> fetchCalls = [];
  Map<String, List<RawBankEmail>> emailsByEmail = {};

  @override
  Future<Map<String, ImapSyncConfig>> loadAllWalletConfigs() async =>
      Map<String, ImapSyncConfig>.from(storedConfigs);

  @override
  Future<void> saveWalletConfig(
    ImapSyncConfig config, {
    String? storageKey,
  }) async {
    storedConfigs[storageKey ?? config.walletName] = config;
  }

  @override
  Future<void> removeWalletConfig(String storageKey) async {
    storedConfigs.remove(storageKey);
  }

  @override
  Future<Result<List<RawBankEmail>, Exception>> fetchRecentEmails({
    required String email,
    required String appPassword,
    String host = 'imap.gmail.com',
    int port = 993,
    int daysBack = 7,
    SyncDateRange? dateRange,
    int? maxMessages,
    Set<String> syncedUids = const {},
  }) async {
    fetchCalls.add(
      _ImapFetchCall(
        email: email,
        dateRange: dateRange,
        syncedUids: syncedUids,
      ),
    );
    return Ok(emailsByEmail[email] ?? const []);
  }
}

class _OAuthCall {
  _OAuthCall({
    required this.query,
    required this.dateRange,
    required this.skipUids,
    required this.historyId,
  });

  final String query;
  final SyncDateRange? dateRange;
  final Set<String> skipUids;
  final String? historyId;
}

class _FakeGoogleGmailApiService extends GoogleGmailApiService {
  final List<_OAuthCall> calls = [];
  String accountEmail = 'user@gmail.com';
  List<RawBankEmail> emailsToReturn = const [];

  @override
  String? get currentEmail => accountEmail;

  @override
  Future<
    Result<
      ({String email, List<RawBankEmail> emails, String? historyId}),
      Exception
    >
  >
  signInAndFetch({
    int maxMessages = 50,
    String query = 'newer_than:7d',
    SyncDateRange? dateRange,
    Set<String> skipUids = const {},
    bool interactive = true,
    String? historyId,
    String? expectedEmail,
  }) async {
    calls.add(
      _OAuthCall(
        query: query,
        dateRange: dateRange,
        skipUids: skipUids,
        historyId: historyId,
      ),
    );
    final normalized = dateRange?.normalized();
    final filtered = normalized == null
        ? emailsToReturn
        : emailsToReturn
              .where((e) => normalized.contains(e.receivedAt))
              .toList(growable: false);
    return Ok((
      email: accountEmail,
      emails: filtered,
      historyId: 'hist-999',
    ));
  }
}

RawBankEmail _timoEmail({
  required String uid,
  required DateTime receivedAt,
  required int amount,
  String note = 'Ca phe',
}) {
  return RawBankEmail(
    uid: uid,
    from: 'support@timo.vn',
    subject: 'Thông báo biến động số dư Timo',
    body:
        'Tài khoản Spend Account của bạn vừa giảm $amount VND lúc 09:00. Mô tả: $note. Số dư hiện tại: 5,000,000 VND.',
    receivedAt: receivedAt,
    senderVerified: true,
  );
}

RawBankEmail _momoEmail({
  required String uid,
  required DateTime receivedAt,
  required int amount,
}) {
  return RawBankEmail(
    uid: uid,
    from: 'no-reply@momo.vn',
    subject: 'MoMo: Nhận tiền thành công',
    body: 'Bạn vừa nhận $amount đ từ NGUYEN VAN A. Số dư ví: 1,200,000 đ.',
    receivedAt: receivedAt,
    senderVerified: true,
  );
}

void main() {
  group('SyncDateRange', () {
    test('normalizes reversed dates and strips time-of-day', () {
      final range = SyncDateRange(
        from: DateTime(2026, 3, 20, 18, 45),
        to: DateTime(2026, 3, 10, 9, 15),
      ).normalized();

      expect(range.from, DateTime(2026, 3, 10));
      expect(range.to, DateTime(2026, 3, 20));
      expect(range.formatShort(), '10/03 - 20/03');
      expect(range.formatFull(), '10/03/2026 - 20/03/2026');
    });

    test('contains is inclusive of full local calendar days', () {
      final range = SyncDateRange(
        from: DateTime(2026, 3, 10),
        to: DateTime(2026, 3, 15),
      );

      expect(range.contains(DateTime(2026, 3, 9, 23, 59, 59)), isFalse);
      expect(range.contains(DateTime(2026, 3, 10, 0, 0, 0)), isTrue);
      expect(range.contains(DateTime(2026, 3, 15, 23, 59, 59)), isTrue);
      expect(range.contains(DateTime(2026, 3, 16, 0, 0, 0)), isFalse);
    });

    test('includesToday detects whether range covers today', () {
      final ref = DateTime(2026, 4, 15, 14, 0);
      expect(
        SyncDateRange(
          from: DateTime(2026, 4, 1),
          to: DateTime(2026, 4, 14),
        ).includesToday(now: ref),
        isFalse,
      );
      expect(
        SyncDateRange(
          from: DateTime(2026, 4, 10),
          to: DateTime(2026, 4, 15),
        ).includesToday(now: ref),
        isTrue,
      );
    });
  });

  group('IMAP & Gmail API date range query builders', () {
    test('ImapEmailSyncService.buildImapSearchCriteria pads SINCE/BEFORE by 1 day', () {
      final criteria = ImapEmailSyncService.buildImapSearchCriteria(
        dateRange: SyncDateRange(
          from: DateTime(2026, 3, 10),
          to: DateTime(2026, 3, 15),
        ),
        lastUid: 120,
      );

      expect(criteria, 'SINCE 09-Mar-2026 BEFORE 17-Mar-2026');
    });

    test('GoogleGmailApiService.buildDateRangeQuery builds after/before epoch query', () {
      final range = SyncDateRange(
        from: DateTime(2026, 3, 10),
        to: DateTime(2026, 3, 12),
      );
      final query = GoogleGmailApiService.buildDateRangeQuery(range);
      final expectedAfter =
          DateTime(2026, 3, 10)
              .subtract(const Duration(minutes: 2))
              .millisecondsSinceEpoch ~/
          1000;
      final expectedBefore =
          DateTime(2026, 3, 13)
              .add(const Duration(minutes: 2))
              .millisecondsSinceEpoch ~/
          1000;

      expect(query, 'after:$expectedAfter before:$expectedBefore');
    });
  });

  group('AutoSyncViewModel per-wallet date range sync', () {
    late InMemoryCashEntryRepository cashRepo;
    late InMemoryBudgetRepository budgetRepo;
    late InMemoryCategoryTagRepository catRepo;
    late _FakeImapEmailSyncService imapService;
    late _FakeGoogleGmailApiService oauthService;
    late AutoSyncViewModel vm;

    setUp(() async {
      cashRepo = InMemoryCashEntryRepository(
        storage: LocalCashStorageService(seed: const []),
      );
      budgetRepo = InMemoryBudgetRepository();
      catRepo = InMemoryCategoryTagRepository();
      imapService = _FakeImapEmailSyncService();
      oauthService = _FakeGoogleGmailApiService();

      imapService.storedConfigs[AutoSyncState.methodStorageKey('Timo', 'imap')] =
          ImapSyncConfig(
            walletName: 'Timo',
            method: 'imap',
            email: 'timo@gmail.com',
            appPassword: 'abcd efgh ijkl mnop',
            enabled: true,
            lastSyncAt: DateTime(2026, 4, 15, 10, 0),
            syncedUids: const {'1:50'},
          );
      imapService.storedConfigs[AutoSyncState.methodStorageKey('MoMo', 'imap')] =
          ImapSyncConfig(
            walletName: 'MoMo',
            method: 'imap',
            email: 'momo@gmail.com',
            appPassword: 'qrst uvwx yzab cdef',
            enabled: true,
            lastSyncAt: DateTime(2026, 4, 15, 10, 0),
            syncedUids: const {'1:80'},
          );

      vm = AutoSyncViewModel(
        repository: cashRepo,
        budgetRepository: budgetRepo,
        categoryTagRepository: catRepo,
        notificationBridge: _FakeNotificationBridge(),
        emailSyncService: imapService,
        googleGmailApiService: oauthService,
      );
      await vm.loadGmailConfig();
    });

    tearDown(() {
      vm.dispose();
    });

    test('maintains independent SyncDateRange per wallet and clears individually', () {
      final timoRange = SyncDateRange(
        from: DateTime(2026, 3, 1),
        to: DateTime(2026, 3, 15),
      );
      final momoRange = SyncDateRange(
        from: DateTime(2026, 4, 1),
        to: DateTime(2026, 4, 10),
      );

      vm.setWalletSyncDateRange(walletName: 'Timo', dateRange: timoRange);
      vm.setWalletSyncDateRange(walletName: 'MoMo', dateRange: momoRange);

      expect(vm.state.dateRangeForWallet('Timo'), timoRange);
      expect(vm.state.dateRangeForWallet('MoMo'), momoRange);

      vm.setWalletSyncDateRange(walletName: 'Timo', dateRange: null);
      expect(vm.state.dateRangeForWallet('Timo'), isNull);
      expect(vm.state.dateRangeForWallet('MoMo'), momoRange);
    });

    test('syncGmailNow for a single wallet filters strictly to its selected range and preserves lastSyncAt', () async {
      final timoRange = SyncDateRange(
        from: DateTime(2026, 3, 10),
        to: DateTime(2026, 3, 15),
      );
      vm.setWalletSyncDateRange(walletName: 'Timo', dateRange: timoRange);

      imapService.emailsByEmail['timo@gmail.com'] = [
        _timoEmail(
          uid: '1:49',
          receivedAt: DateTime(2026, 3, 9, 23, 50),
          amount: 11000,
          note: 'Out of range before',
        ),
        _timoEmail(
          uid: '1:50', // already in syncedUids, must still import in custom date range
          receivedAt: DateTime(2026, 3, 12, 9, 0),
          amount: 45000,
          note: 'In range breakfast',
        ),
        _timoEmail(
          uid: '1:51',
          receivedAt: DateTime(2026, 3, 16, 0, 5),
          amount: 99000,
          note: 'Out of range after',
        ),
      ];

      await vm.syncGmailNow(walletName: 'Timo', method: 'imap');

      expect(imapService.fetchCalls, hasLength(1));
      expect(imapService.fetchCalls.single.dateRange, timoRange);
      expect(imapService.fetchCalls.single.syncedUids, isEmpty);

      final entries = (await cashRepo.fetchEntries()).when(
        ok: (items) => items,
        err: (_) => <CashEntry>[],
      );
      expect(entries, hasLength(1));
      expect(entries.single.walletName, 'Timo');
      expect(entries.single.amount, 45000);
      expect(entries.single.occurredAt, DateTime(2026, 3, 12, 9, 0));

      final savedTimo =
          imapService.storedConfigs[AutoSyncState.methodStorageKey('Timo', 'imap')];
      expect(savedTimo?.lastSyncAt, DateTime(2026, 4, 15, 10, 0));
    });

    test('syncGmailNow (Quét tất cả) applies each wallet own dateRange independently', () async {
      final timoRange = SyncDateRange(
        from: DateTime(2026, 3, 1),
        to: DateTime(2026, 3, 5),
      );
      vm.setWalletSyncDateRange(walletName: 'Timo', dateRange: timoRange);
      // MoMo has no custom range (incremental)

      imapService.emailsByEmail['timo@gmail.com'] = [
        _timoEmail(
          uid: '1:60',
          receivedAt: DateTime(2026, 3, 3, 10, 0),
          amount: 30000,
        ),
      ];
      imapService.emailsByEmail['momo@gmail.com'] = [
        _momoEmail(
          uid: '1:81',
          receivedAt: DateTime(2026, 4, 15, 11, 0),
          amount: 150000,
        ),
      ];

      await vm.syncGmailNow();

      expect(imapService.fetchCalls, hasLength(2));
      final timoCall = imapService.fetchCalls.firstWhere(
        (c) => c.email == 'timo@gmail.com',
      );
      final momoCall = imapService.fetchCalls.firstWhere(
        (c) => c.email == 'momo@gmail.com',
      );
      expect(timoCall.dateRange, timoRange);
      expect(timoCall.syncedUids, isEmpty);
      expect(momoCall.dateRange, isNull);
      expect(momoCall.syncedUids, const {'1:80'});
    });

    test('background sync (interactive: false) ignores manual walletDateRanges', () async {
      vm.setWalletSyncDateRange(
        walletName: 'Timo',
        dateRange: SyncDateRange(
          from: DateTime(2026, 2, 1),
          to: DateTime(2026, 2, 28),
        ),
      );

      await vm.syncGmailNow(interactive: false);

      expect(imapService.fetchCalls, isNotEmpty);
      for (final call in imapService.fetchCalls) {
        expect(call.dateRange, isNull);
      }
    });

    test('syncViaGoogleOAuth uses dateRange, clears historyId/skipUids, and filters emails', () async {
      final vcbRange = SyncDateRange(
        from: DateTime(2026, 3, 10),
        to: DateTime(2026, 3, 12),
      );
      imapService.storedConfigs[AutoSyncState.methodStorageKey('Timo', 'oauth')] =
          ImapSyncConfig(
            walletName: 'Timo',
            method: 'oauth',
            email: 'user@gmail.com',
            enabled: true,
            lastSyncAt: DateTime(2026, 4, 15, 10, 0),
            historyId: 'hist-old',
            syncedUids: const {'oauth-1'},
          );
      await vm.loadGmailConfig();

      oauthService.emailsToReturn = [
        _timoEmail(
          uid: 'oauth-1',
          receivedAt: DateTime(2026, 3, 11, 8, 30),
          amount: 75000,
        ),
        _timoEmail(
          uid: 'oauth-2',
          receivedAt: DateTime(2026, 3, 14, 8, 30),
          amount: 90000,
        ),
      ];

      vm.setWalletSyncDateRange(walletName: 'Timo', dateRange: vcbRange);
      await vm.syncViaGoogleOAuth(walletName: 'Timo');

      expect(oauthService.calls, hasLength(1));
      expect(oauthService.calls.single.dateRange, vcbRange);
      expect(oauthService.calls.single.historyId, isNull);
      expect(oauthService.calls.single.skipUids, isEmpty);

      final entries = (await cashRepo.fetchEntries()).when(
        ok: (items) => items,
        err: (_) => <CashEntry>[],
      );
      expect(entries, hasLength(1));
      expect(entries.single.amount, 75000);
    });

    test('previewWalletEmails applies dateRange and returns only matching transactions', () async {
      final range = SyncDateRange(
        from: DateTime(2026, 3, 5),
        to: DateTime(2026, 3, 6),
      );
      imapService.emailsByEmail['timo@gmail.com'] = [
        _timoEmail(
          uid: '1:10',
          receivedAt: DateTime(2026, 3, 4, 22, 0),
          amount: 12000,
        ),
        _timoEmail(
          uid: '1:11',
          receivedAt: DateTime(2026, 3, 5, 14, 0),
          amount: 64000,
        ),
      ];

      await vm.previewWalletEmails(
        walletName: 'Timo',
        method: 'imap',
        dateRange: range,
      );

      expect(imapService.fetchCalls.last.dateRange, range);
      expect(vm.state.gmailStatusMessage, contains('Tìm thấy 1 thư của Timo'));
      expect(vm.state.gmailStatusMessage, contains('64.000'));
      expect(vm.state.gmailStatusMessage, isNot(contains('12.000')));

      final entries = (await cashRepo.fetchEntries()).when(
        ok: (items) => items,
        err: (_) => <CashEntry>[],
      );
      expect(entries, isEmpty);
    });
  });

  group('WalletSyncDateRangePicker widget', () {
    testWidgets('renders presets and emits range / null on tap', (tester) async {
      SyncDateRange? latest = SyncDateRange(
        from: DateTime(2026, 3, 1),
        to: DateTime(2026, 3, 10),
      );
      SyncDateRange? emitted;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => WalletSyncDateRangePicker(
                walletName: 'Timo',
                selectedRange: latest,
                onChanged: (value) {
                  emitted = value;
                  setState(() => latest = value);
                },
              ),
            ),
          ),
        ),
      );

      expect(find.textContaining('Khoảng ngày của Timo: 01/03/2026 - 10/03/2026'), findsOneWidget);
      expect(find.text('Tự động'), findsOneWidget);
      expect(find.text('Hôm nay'), findsOneWidget);
      expect(find.text('7 ngày'), findsOneWidget);
      expect(find.text('30 ngày'), findsOneWidget);
      expect(find.text('Tháng này'), findsOneWidget);
      expect(find.text('01/03 - 10/03'), findsOneWidget);

      await tester.tap(find.text('7 ngày'));
      await tester.pump();
      expect(emitted, isNotNull);
      expect(emitted!.to.difference(emitted!.from).inDays, 6);

      await tester.tap(find.text('Mặc định'));
      await tester.pump();
      expect(emitted, isNull);
      expect(find.text('Khoảng ngày của Timo: Tự động (thư mới)'), findsOneWidget);
    });
  });
}
