import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/utils/bank_email_parser.dart';
import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:cash_flow/core/utils/reverse_geocoder.dart';
import 'package:cash_flow/core/utils/vietqr_parser.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/data/services/google_gmail_api_service.dart';
import 'package:cash_flow/data/services/imap_email_sync_service.dart';
import 'package:cash_flow/data/services/learned_category_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';

@immutable
class AutoSyncState {
  const AutoSyncState({
    this.notificationListenerEnabled = true,
    this.notificationPermissionGranted = false,
    this.notificationListenerConnected = false,
    this.postNotificationsGranted = false,
    this.selectedBankApp = const SupportedBankApp(
      id: 'vcb',
      name: 'Vietcombank',
      scheme: 'vietcombank://',
      androidPackage: 'com.VCB',
    ),
    this.pendingQrPayload,
    this.lastParsedPreview,
    this.widgetSnapshot = const HomeWidgetSnapshot(
      todayExpense: 0,
      todayCount: 0,
      monthExpense: 0,
      monthIncome: 0,
      monthlyBudgetRemaining: null,
    ),
    this.statusMessage,
    this.customPackages = const {},
    this.unmatchedNotifications = const [],
    this.lastCompletedPendingEntry,
    this.gmailEmail = '',
    this.gmailImapHost = 'imap.gmail.com',
    this.gmailEnabled = false,
    this.isSyncingGmail = false,
    this.lastGmailSyncAt,
    this.gmailStatusMessage,
    this.googleOAuthEmail = '',
    this.walletEmailConfigs = const {},
    this.walletMethodErrors = const {},
    this.walletDateRanges = const {},
  });

  final bool notificationListenerEnabled;
  final bool notificationPermissionGranted;
  final bool notificationListenerConnected;
  final bool postNotificationsGranted;
  final SupportedBankApp selectedBankApp;
  final VietQrPayload? pendingQrPayload;
  final ParsedBankTransaction? lastParsedPreview;
  final HomeWidgetSnapshot widgetSnapshot;
  final String? statusMessage;
  final Map<String, String> customPackages;
  final List<RawBankNotification> unmatchedNotifications;
  final CashEntry? lastCompletedPendingEntry;
  final String gmailEmail;
  final String gmailImapHost;
  final bool gmailEnabled;
  final bool isSyncingGmail;
  final DateTime? lastGmailSyncAt;
  final String? gmailStatusMessage;
  final String googleOAuthEmail;
  final Map<String, ImapSyncConfig> walletEmailConfigs;
  final Map<String, String> walletMethodErrors;
  final Map<String, SyncDateRange> walletDateRanges;

  SyncDateRange? dateRangeForWallet(String walletName) =>
      walletDateRanges[walletName];

  static String methodStorageKey(String walletName, String method) =>
      '$walletName::$method';

  ImapSyncConfig? configForWallet(String walletName, {String? method}) {
    if (method != null) {
      final keyed = walletEmailConfigs[methodStorageKey(walletName, method)];
      if (keyed != null) return keyed;
      final legacy = walletEmailConfigs[walletName];
      if (legacy != null && legacy.method == method) return legacy;
      return null;
    }
    return walletEmailConfigs[methodStorageKey(walletName, 'oauth')] ??
        walletEmailConfigs[methodStorageKey(walletName, 'imap')] ??
        walletEmailConfigs[walletName];
  }

  List<ImapSyncConfig> configsForWallet(String walletName) {
    final result = <ImapSyncConfig>[];
    final oauth = configForWallet(walletName, method: 'oauth');
    if (oauth != null) result.add(oauth);
    final imap = configForWallet(walletName, method: 'imap');
    if (imap != null) result.add(imap);
    return result;
  }

  String? methodErrorFor(String walletName, String method) =>
      walletMethodErrors[methodStorageKey(walletName, method)];

  AutoSyncState copyWith({
    bool? notificationListenerEnabled,
    bool? notificationPermissionGranted,
    bool? notificationListenerConnected,
    bool? postNotificationsGranted,
    SupportedBankApp? selectedBankApp,
    VietQrPayload? pendingQrPayload,
    bool clearPendingQr = false,
    ParsedBankTransaction? lastParsedPreview,
    bool clearPreview = false,
    HomeWidgetSnapshot? widgetSnapshot,
    String? statusMessage,
    bool clearStatus = false,
    Map<String, String>? customPackages,
    List<RawBankNotification>? unmatchedNotifications,
    CashEntry? lastCompletedPendingEntry,
    String? gmailEmail,
    String? gmailImapHost,
    bool? gmailEnabled,
    bool? isSyncingGmail,
    DateTime? lastGmailSyncAt,
    bool clearLastGmailSyncAt = false,
    String? gmailStatusMessage,
    bool clearGmailStatus = false,
    String? googleOAuthEmail,
    Map<String, ImapSyncConfig>? walletEmailConfigs,
    Map<String, String>? walletMethodErrors,
    Map<String, SyncDateRange>? walletDateRanges,
  }) {
    return AutoSyncState(
      notificationListenerEnabled:
          notificationListenerEnabled ?? this.notificationListenerEnabled,
      notificationPermissionGranted:
          notificationPermissionGranted ?? this.notificationPermissionGranted,
      notificationListenerConnected:
          notificationListenerConnected ?? this.notificationListenerConnected,
      postNotificationsGranted:
          postNotificationsGranted ?? this.postNotificationsGranted,
      selectedBankApp: selectedBankApp ?? this.selectedBankApp,
      pendingQrPayload: clearPendingQr
          ? null
          : (pendingQrPayload ?? this.pendingQrPayload),
      lastParsedPreview: clearPreview
          ? null
          : lastParsedPreview ?? this.lastParsedPreview,
      widgetSnapshot: widgetSnapshot ?? this.widgetSnapshot,
      statusMessage: clearStatus ? null : (statusMessage ?? this.statusMessage),
      customPackages: customPackages ?? this.customPackages,
      unmatchedNotifications:
          unmatchedNotifications ?? this.unmatchedNotifications,
      lastCompletedPendingEntry:
          lastCompletedPendingEntry ?? this.lastCompletedPendingEntry,
      gmailEmail: gmailEmail ?? this.gmailEmail,
      gmailImapHost: gmailImapHost ?? this.gmailImapHost,
      gmailEnabled: gmailEnabled ?? this.gmailEnabled,
      isSyncingGmail: isSyncingGmail ?? this.isSyncingGmail,
      lastGmailSyncAt: clearLastGmailSyncAt
          ? null
          : (lastGmailSyncAt ?? this.lastGmailSyncAt),
      gmailStatusMessage: clearGmailStatus
          ? null
          : (gmailStatusMessage ?? this.gmailStatusMessage),
      googleOAuthEmail: googleOAuthEmail ?? this.googleOAuthEmail,
      walletEmailConfigs: walletEmailConfigs ?? this.walletEmailConfigs,
      walletMethodErrors: walletMethodErrors ?? this.walletMethodErrors,
      walletDateRanges: walletDateRanges ?? this.walletDateRanges,
    );
  }
}

class AutoSyncViewModel extends ChangeNotifier {
  AutoSyncViewModel({
    required this._repository,
    required this._budgetRepository,
    this.categoryTagRepository,
    bool Function()? hideAmountsInNotifications,
    this._shouldSaveLocation,
    this._emailAvailable = true,
    BankNotificationBridge? notificationBridge,
    ImapEmailSyncService? emailSyncService,
    GoogleGmailApiService? googleGmailApiService,
    this.learnedCategoryService,
  }) : _hideAmounts = hideAmountsInNotifications,
       _bridge = notificationBridge ?? BankNotificationBridge(),
       _emailSyncService = emailSyncService ?? ImapEmailSyncService(),
       _googleGmailApiService =
           googleGmailApiService ?? GoogleGmailApiService();

  final CashEntryRepository _repository;
  final BudgetRepository _budgetRepository;
  final CategoryTagRepository? categoryTagRepository;
  final LearnedCategoryService? learnedCategoryService;
  final bool _emailAvailable;
  final bool Function()? _hideAmounts;
  final Future<bool> Function()? _shouldSaveLocation;
  final BankNotificationBridge _bridge;
  final ImapEmailSyncService _emailSyncService;
  final GoogleGmailApiService _googleGmailApiService;
  Future<void> _importTail = Future.value();
  final Set<String> _seenEvents = {};
  StreamSubscription<RawBankNotification>? _subscription;
  int _entrySeq = 0;
  DateTime? _lastAutoMailSyncAt;
  Future<void>? _notificationStartup;
  bool _captureConfigLoaded = false;
  bool _disposed = false;

  AutoSyncState _state = const AutoSyncState();
  AutoSyncState get state => _state;

  void setWalletSyncDateRange({
    required String walletName,
    SyncDateRange? dateRange,
  }) {
    final key = walletName.trim();
    if (key.isEmpty) return;
    final nextRanges = Map<String, SyncDateRange>.from(_state.walletDateRanges);
    if (dateRange == null) {
      nextRanges.remove(key);
    } else {
      nextRanges[key] = dateRange.normalized();
    }
    _emit(_state.copyWith(walletDateRanges: nextRanges));
  }

  Future<void> refreshWidgetSnapshot() async {
    final entriesRes = await _repository.fetchEntries();
    final budgetsRes = await _budgetRepository.fetchBudgets();
    entriesRes.when(
      ok: (entries) => budgetsRes.when(
        ok: (items) {
          final snapshot = HomeWidgetSnapshot.fromData(
            entries: entries,
            budgets: items,
          );
          _emit(_state.copyWith(widgetSnapshot: snapshot));
          unawaited(_bridge.updateHomeWidgets(snapshot));
        },
        err: (_) {},
      ),
      err: (_) {},
    );
  }

  Stream<String> get tappedTransactionIds => _bridge.tappedTransactionIds;
  Stream<String> get widgetActions => _bridge.widgetActions;
  Future<String?> consumeWidgetAction() => _bridge.consumeWidgetAction();

  Future<String?> consumeTappedTransactionId() =>
      _bridge.consumeTappedTransactionId();

  Future<void> checkNotificationPermission() async {
    final results = await Future.wait([
      _bridge.isPermissionGranted(),
      _bridge.isListenerConnected(),
      _bridge.isPostNotificationGranted(),
    ]);
    _emit(
      _state.copyWith(
        notificationPermissionGranted: results[0],
        notificationListenerConnected: results[1],
        postNotificationsGranted: results[2],
      ),
    );
  }

  Future<void> requestNotificationDelivery() async {
    await _bridge.requestPostNotificationPermission();
    await checkNotificationPermission();
  }

  Future<void> openNotificationPermissionSettings() async {
    await _bridge.openNotificationSettings();
  }

  Future<void> startListeningNotifications() => _notificationStartup ??=
      _startNotifications().whenComplete(() => _notificationStartup = null);

  Future<void> _startNotifications() async {
    await checkNotificationPermission();
    if (!_captureConfigLoaded) {
      final saved = await _bridge.loadCaptureConfiguration();
      if (saved != null) {
        _emit(
          _state.copyWith(
            notificationListenerEnabled: saved.enabled,
            customPackages: saved.packages,
          ),
        );
        BankNotificationParser.customPackageToBank.addAll(saved.packages);
      }
      if (saved != null) {
        await _saveCaptureConfiguration(saved.enabled, saved.packages);
      }
      _captureConfigLoaded = true;
    }
    if (_disposed) return;
    _subscription ??= _bridge.notifications.listen((item) {
      unawaited(_consumeLiveNotification(item));
    }, onError: (Object _) {});
    if (_state.notificationListenerEnabled) {
      try {
        await _processPendingNotifications();
      } on Exception {
        _reportNotificationRetry();
      }
    }
    if (_emailAvailable) {
      try {
        await loadGmailConfig();
        unawaited(_syncConfiguredMailSilently());
      } on Exception {
        _emit(
          _state.copyWith(
            gmailStatusMessage: 'Không đọc được cấu hình đồng bộ email.',
          ),
        );
      }
    }
  }

  Future<void> _processPendingNotifications() async {
    RawBankNotification? after;
    var processedAny = false;
    var retainedFailed = false;
    while (!_disposed && _state.notificationListenerEnabled) {
      final page = await _bridge.pendingPage(after: after);
      if (page.isEmpty) break;
      final acknowledged = <String>[];
      for (final item in page) {
        if (_disposed || !_state.notificationListenerEnabled) break;
        if (await _processNotification(item, refresh: false)) {
          processedAny = true;
          final id = item.eventId;
          if (id != null) acknowledged.add(id);
        } else {
          retainedFailed = true;
        }
      }
      await _bridge.acknowledgeAll(acknowledged);
      if (page.length < BankNotificationBridge.pendingPageSize ||
          page.last.eventId == null) {
        break;
      }
      after = page.last;
    }
    if (processedAny && !_disposed) await refreshWidgetSnapshot();
    if (retainedFailed) _reportNotificationRetry();
  }

  Future<void> _consumeLiveNotification(RawBankNotification item) async {
    if (_disposed || !_state.notificationListenerEnabled) return;
    if (await _processNotification(item) && item.eventId != null) {
      try {
        await _bridge.acknowledgeAll([item.eventId!]);
      } on Exception {
        _reportNotificationRetry();
      }
    }
  }

  Future<bool> _processNotification(
    RawBankNotification item, {
    bool refresh = true,
  }) async {
    try {
      await _handleIncomingNotification(item, refresh: refresh);
      return true;
    } on Exception {
      _reportNotificationRetry();
      return false;
    }
  }

  void _reportNotificationRetry() {
    _emit(
      _state.copyWith(
        statusMessage: 'CashFlow sẽ thử lại các thông báo chưa lưu.',
      ),
    );
  }

  Future<void> _syncConfiguredMailSilently() async {
    if (_state.isSyncingGmail) return;
    if (!_state.walletEmailConfigs.values.any(
      (c) => c.enabled && c.isConfigured,
    )) {
      return;
    }
    final now = DateTime.now();
    if (_lastAutoMailSyncAt != null &&
        now.difference(_lastAutoMailSyncAt!) < const Duration(minutes: 2)) {
      return;
    }
    _lastAutoMailSyncAt = now;
    await syncGmailNow(interactive: false);
  }

  Future<void> loadGmailConfig() async {
    final configs = await _emailSyncService.loadAllWalletConfigs();
    final first = configs.values.firstOrNull;
    _emit(
      _state.copyWith(
        walletEmailConfigs: configs,
        gmailEmail: first?.email ?? '',
        gmailImapHost: first?.imapHost ?? 'imap.gmail.com',
        gmailEnabled: configs.values.any((c) => c.enabled && c.isConfigured),
        lastGmailSyncAt: first?.lastSyncAt,
      ),
    );
  }

  void setWalletDateRange(String walletName, SyncDateRange? range) {
    final next = {..._state.walletDateRanges};
    if (range == null) {
      next.remove(walletName);
    } else {
      next[walletName] = range.normalized();
    }
    _emit(_state.copyWith(walletDateRanges: next));
  }

  Future<void> connectAndSyncGmail({
    required String walletName,
    required String email,
    required String appPassword,
    String imapHost = 'imap.gmail.com',
    SyncDateRange? dateRange,
  }) async {
    final cleanEmail = email.trim();
    final cleanPass = appPassword.replaceAll(' ', '').trim();
    if (cleanEmail.isEmpty || cleanPass.isEmpty) {
      _emit(
        _state.copyWith(
          gmailStatusMessage:
              'Vui lòng nhập đầy đủ Email và Mật khẩu ứng dụng.',
        ),
      );
      return;
    }

    final existing =
        _state.configForWallet(walletName, method: 'imap') ??
        ImapSyncConfig(walletName: walletName, method: 'imap');
    final resetSync =
        existing.email.toLowerCase() != cleanEmail.toLowerCase() ||
        existing.imapHost.toLowerCase() != imapHost.trim().toLowerCase();
    final effectiveRange =
        (dateRange ?? _state.dateRangeForWallet(walletName))?.normalized();
    final isFirstConnect =
        effectiveRange == null && (existing.lastSyncAt == null || resetSync);
    final updated = existing.copyWith(
      walletName: walletName,
      method: 'imap',
      email: cleanEmail,
      appPassword: cleanPass,
      imapHost: imapHost.trim().isEmpty ? 'imap.gmail.com' : imapHost.trim(),
      enabled: true,
      resetSync: resetSync,
    );
    final storageKey = AutoSyncState.methodStorageKey(walletName, 'imap');
    if (isFirstConnect) {
      _emit(
        _state.copyWith(
          isSyncingGmail: true,
          gmailStatusMessage: 'Đang kiểm tra kết nối IMAP cho $walletName...',
        ),
      );
      final checkRes = await _emailSyncService.fetchRecentEmails(
        email: updated.email,
        appPassword: updated.appPassword,
        host: updated.imapHost,
        daysBack: 2,
      );
      await checkRes.when(
        ok: (emails) async {
          final baseline = updated.copyWith(
            lastSyncAt: DateTime.now(),
            syncedUids: {
              ...updated.syncedUids,
              ...emails.map((e) => e.uid),
            },
          );
          await _emailSyncService.saveWalletConfig(
            baseline,
            storageKey: storageKey,
          );
          final refreshed = await _emailSyncService.loadAllWalletConfigs();
          final nextErrors = {..._state.walletMethodErrors}..remove(storageKey);
          _emit(
            _state.copyWith(
              walletEmailConfigs: refreshed,
              walletMethodErrors: nextErrors,
              gmailEmail: baseline.email,
              gmailImapHost: baseline.imapHost,
              gmailEnabled: true,
              isSyncingGmail: false,
              gmailStatusMessage:
                  'Đã kết nối IMAP cho $walletName · Sẽ tự ghi nhận giao dịch mới từ bây giờ.',
            ),
          );
        },
        err: (err) async {
          final msg = err.toString().replaceFirst('Exception: ', '');
          _emit(
            _state.copyWith(
              isSyncingGmail: false,
              walletMethodErrors: {..._state.walletMethodErrors, storageKey: msg},
              gmailStatusMessage: msg,
            ),
          );
        },
      );
      return;
    }

    await _emailSyncService.saveWalletConfig(updated, storageKey: storageKey);
    final nextMap = {..._state.walletEmailConfigs, storageKey: updated};
    final nextErrors = {..._state.walletMethodErrors}..remove(storageKey);
    _emit(
      _state.copyWith(
        walletEmailConfigs: nextMap,
        walletMethodErrors: nextErrors,
        gmailEmail: updated.email,
        gmailImapHost: updated.imapHost,
        gmailEnabled: true,
        clearGmailStatus: true,
      ),
    );
    await syncGmailNow(
      walletName: walletName,
      method: 'imap',
      dateRange: effectiveRange,
    );
  }

  static String _buildIncrementalOAuthQuery(ImapSyncConfig? config) {
    final last = config?.lastSyncAt;
    if (last == null) return 'newer_than:7d';
    // Overlap by 2 minutes so burst emails at the same second aren't missed.
    final since = last.subtract(const Duration(minutes: 2));
    return 'after:${since.millisecondsSinceEpoch ~/ 1000}';
  }

  static int _imapDaysBack(ImapSyncConfig config) {
    final last = config.lastSyncAt;
    if (last == null) return 7;
    final elapsed = DateTime.now().difference(last).inDays;
    return elapsed < 6 ? 7 : elapsed + 2;
  }

  Future<void> syncGmailNow({
    String? walletName,
    String? method,
    SyncDateRange? dateRange,
    bool interactive = true,
  }) async {
    if (_state.isSyncingGmail) return;
    final explicitRange = dateRange?.normalized();
    final effectiveRange =
        (explicitRange ??
                (interactive && walletName != null
                    ? _state.dateRangeForWallet(walletName)
                    : null))
            ?.normalized();
    final targets = walletName != null
        ? (method != null
              ? [
                  if (_state.configForWallet(walletName, method: method) !=
                      null)
                    _state.configForWallet(walletName, method: method)!,
                ]
              : _state
                    .configsForWallet(walletName)
                    .where((c) => c.enabled && c.isConfigured)
                    .toList())
        : _state.walletEmailConfigs.values
              .where(
                (c) =>
                    c.enabled &&
                    c.isConfigured &&
                    (method == null || c.method == method),
              )
              .toList();

    if (targets.isEmpty) {
      _emit(
        _state.copyWith(
          gmailStatusMessage: walletName != null
              ? 'Ví $walletName chưa cấu hình Email.'
              : 'Chưa có ví nào cấu hình Email.',
        ),
      );
      return;
    }

    try {
      var totalAdded = 0;
      var totalChecked = 0;
      String? lastError;
      final nextErrors = {..._state.walletMethodErrors};
      final rangeSuffix =
          effectiveRange != null ? ' (${effectiveRange.formatShort()})' : '';

      for (final config in targets) {
        final configRange =
            (explicitRange ??
                    (interactive
                        ? _state.dateRangeForWallet(config.walletName)
                        : null))
                ?.normalized();
        final configRangeSuffix = configRange != null
            ? ' (${configRange.formatShort()})'
            : '';
        final errKey = AutoSyncState.methodStorageKey(
          config.walletName,
          config.method,
        );
        _emit(
          _state.copyWith(
            isSyncingGmail: true,
            gmailStatusMessage:
                'Đang quét thư ${config.method.toUpperCase()} cho ví ${config.walletName}$configRangeSuffix (${config.email})...',
          ),
        );

        if (config.method == 'oauth') {
          if (!interactive && _googleGmailApiService.currentEmail == null) {
            continue;
          }
          final res = await _googleGmailApiService.signInAndFetch(
            maxMessages: 50,
            query: _buildIncrementalOAuthQuery(config),
            dateRange: configRange,
            skipUids: configRange != null ? const {} : config.syncedUids,
            historyId: configRange != null ? null : config.historyId,
            expectedEmail: config.email,
            interactive: interactive,
          );
          await res.when(
            ok: (data) async {
              nextErrors.remove(errKey);
              totalChecked += data.emails.length;
              totalAdded += await _processEmailsForWallet(
                config: config.copyWith(
                  email: data.email,
                  historyId:
                      configRange == null ? data.historyId : config.historyId,
                ),
                emails: data.emails,
                idPrefix: 'oauth',
                dateRange: configRange,
              );
            },
            err: (err) async {
              final msg = err.toString().replaceFirst('Exception: ', '');
              lastError = msg;
              nextErrors[errKey] = msg;
            },
          );
        } else {
          final res = await _emailSyncService.fetchRecentEmails(
            email: config.email,
            appPassword: config.appPassword,
            host: config.imapHost,
            syncedUids: configRange != null ? const {} : config.syncedUids,
            daysBack: _imapDaysBack(config),
            dateRange: configRange,
          );
          await res.when(
            ok: (emails) async {
              nextErrors.remove(errKey);
              totalChecked += emails.length;
              totalAdded += await _processEmailsForWallet(
                config: config,
                emails: emails,
                idPrefix: 'gmail',
                dateRange: configRange,
              );
            },
            err: (err) async {
              final msg = err.toString().replaceFirst('Exception: ', '');
              lastError = msg;
              nextErrors[errKey] = msg;
            },
          );
        }
      }

      final refreshed = await _emailSyncService.loadAllWalletConfigs();
      await refreshWidgetSnapshot();
      final now = DateTime.now();
      _emit(
        _state.copyWith(
          walletEmailConfigs: refreshed,
          walletMethodErrors: nextErrors,
          isSyncingGmail: false,
          lastGmailSyncAt: lastError == null ? now : null,
          gmailStatusMessage:
              lastError ??
              (totalAdded > 0
                  ? 'Đã đồng bộ $totalAdded giao dịch mới từ $totalChecked thư$rangeSuffix.'
                  : 'Đã kiểm tra $totalChecked thư$rangeSuffix · không có giao dịch mới.'),
        ),
      );
    } on Exception {
      _emit(
        _state.copyWith(
          gmailStatusMessage:
              'Đồng bộ bị gián đoạn. Tiến độ chưa lưu sẽ được thử lại.',
        ),
      );
    } finally {
      _emit(_state.copyWith(isSyncingGmail: false));
    }
  }

  Future<int> _processEmailsForWallet({
    required ImapSyncConfig config,
    required List<RawBankEmail> emails,
    required String idPrefix,
    SyncDateRange? dateRange,
  }) async {
    final normalizedRange = dateRange?.normalized();
    final seen = Set<String>.from(config.syncedUids);
    var addedCount = 0;
    final walletBank = SupportedBankApp.resolveForWallet(config.walletName);
    final ambiguousWallet =
        walletBank != null &&
        (categoryTagRepository?.currentWallets
                    .where(
                      (wallet) =>
                          SupportedBankApp.resolveForWallet(wallet.name)?.id ==
                          walletBank.id,
                    )
                    .length ??
                0) >
            1;
    final ordered = (normalizedRange == null
            ? emails
            : emails.where((mail) => normalizedRange.contains(mail.receivedAt)))
        .toList()
      ..sort((a, b) => a.receivedAt.compareTo(b.receivedAt));

    for (final mail in ordered) {
      if (normalizedRange == null && seen.contains(mail.uid)) continue;
      final parsed = BankEmailParser.parse(mail);
      if (parsed == null ||
          parsed.currencyCode != 'VND' ||
          (walletBank != null &&
              walletBank.id !=
                  SupportedBankApp.resolveForWallet(parsed.bankName)?.id)) {
        seen.add(mail.uid);
        continue;
      }

      final result = await _saveOrCompleteParsedTransaction(
        parsed,
        source: CashEntrySource.gmail,
        occurredAt: mail.receivedAt,
        idPrefix: idPrefix,
        walletOverride: config.walletName,
        eventId: jsonEncode([
          idPrefix,
          if (config.method == 'imap') config.imapHost.toLowerCase(),
          config.email.toLowerCase(),
          mail.uid,
        ]),
        review: !mail.senderVerified || walletBank == null || ambiguousWallet,
        notify: false,
      );
      seen.add(mail.uid);
      if (!result.wasDuplicate && !result.entry.isPending) {
        addedCount++;
        _emit(_state.copyWith(lastParsedPreview: parsed));
      }
    }

    await _emailSyncService.saveWalletConfig(
      config.copyWith(
        lastSyncAt: normalizedRange != null
            ? (config.lastSyncAt ?? DateTime.now())
            : DateTime.now(),
        syncedUids: seen,
      ),
      storageKey: AutoSyncState.methodStorageKey(
        config.walletName,
        config.method,
      ),
    );
    return addedCount;
  }

  Future<void> disconnectGmail({
    required String walletName,
    String? method,
  }) async {
    if (_state.isSyncingGmail) return;
    final targetMethod = method ?? 'imap';
    final storageKey = AutoSyncState.methodStorageKey(walletName, targetMethod);
    final cfg = _state.configForWallet(walletName, method: targetMethod);
    if ((targetMethod == 'oauth' || cfg?.method == 'oauth') &&
        !_state.walletEmailConfigs.entries.any(
          (pair) =>
              pair.value.walletName != walletName &&
              pair.value.method == 'oauth',
        )) {
      await _googleGmailApiService.signOut();
    }
    await _emailSyncService.removeWalletConfig(storageKey);
    final nextMap = {..._state.walletEmailConfigs}..remove(storageKey);
    if (nextMap[walletName]?.method == targetMethod) {
      await _emailSyncService.removeWalletConfig(walletName);
      nextMap.remove(walletName);
    }
    final nextErrors = {..._state.walletMethodErrors}..remove(storageKey);
    _emit(
      _state.copyWith(
        walletEmailConfigs: nextMap,
        walletMethodErrors: nextErrors,
        gmailEnabled: nextMap.values.any((c) => c.enabled && c.isConfigured),
        isSyncingGmail: false,
        gmailStatusMessage:
            'Đã ngắt kết nối ${targetMethod.toUpperCase()} cho ví $walletName.',
      ),
    );
  }

  Future<void> syncViaGoogleOAuth({
    required String walletName,
    SyncDateRange? dateRange,
  }) async {
    if (_state.isSyncingGmail) return;
    final effectiveRange =
        (dateRange ?? _state.dateRangeForWallet(walletName))?.normalized();
    final rangeSuffix =
        effectiveRange != null ? ' (${effectiveRange.formatShort()})' : '';
    final storageKey = AutoSyncState.methodStorageKey(walletName, 'oauth');
    _emit(
      _state.copyWith(
        isSyncingGmail: true,
        gmailStatusMessage:
            'Đang đăng nhập Google cho ví $walletName$rangeSuffix...',
      ),
    );

    try {
      final existing = _state.configForWallet(walletName, method: 'oauth');
      final isFirstConnect =
          effectiveRange == null &&
          (existing == null || existing.lastSyncAt == null);
      final res = await _googleGmailApiService.signInAndFetch(
        maxMessages: isFirstConnect ? 20 : 50,
        query: isFirstConnect
            ? 'newer_than:2d'
            : _buildIncrementalOAuthQuery(existing),
        dateRange: effectiveRange,
        skipUids: effectiveRange != null
            ? const {}
            : (existing?.syncedUids ?? const {}),
        historyId: effectiveRange != null ? null : existing?.historyId,
        expectedEmail: existing?.email,
      );
      await res.when(
        ok: (data) async {
          final base =
              existing ??
              ImapSyncConfig(walletName: walletName, method: 'oauth');
          final config = base.copyWith(
            walletName: walletName,
            method: 'oauth',
            email: data.email,
            enabled: true,
            historyId: effectiveRange == null
                ? data.historyId
                : (existing?.historyId ?? data.historyId),
          );
          if (isFirstConnect) {
            final baseline = config.copyWith(
              lastSyncAt: DateTime.now(),
              syncedUids: {
                ...config.syncedUids,
                ...data.emails.map((e) => e.uid),
              },
            );
            await _emailSyncService.saveWalletConfig(
              baseline,
              storageKey: storageKey,
            );
            final refreshed = await _emailSyncService.loadAllWalletConfigs();
            final nextErrors = {..._state.walletMethodErrors}
              ..remove(storageKey);
            _emit(
              _state.copyWith(
                walletEmailConfigs: refreshed,
                walletMethodErrors: nextErrors,
                gmailEnabled: true,
                isSyncingGmail: false,
                googleOAuthEmail: data.email,
                lastGmailSyncAt: DateTime.now(),
                gmailStatusMessage:
                    'Đã kết nối OAuth (${data.email}) cho ví $walletName · Chờ giao dịch mới từ bây giờ.',
              ),
            );
            return;
          }
          final addedCount = await _processEmailsForWallet(
            config: config,
            emails: data.emails,
            idPrefix: 'oauth',
            dateRange: effectiveRange,
          );
          final refreshed = await _emailSyncService.loadAllWalletConfigs();
          await refreshWidgetSnapshot();
          final nextErrors = {..._state.walletMethodErrors}..remove(storageKey);
          _emit(
            _state.copyWith(
              walletEmailConfigs: refreshed,
              walletMethodErrors: nextErrors,
              gmailEnabled: true,
              isSyncingGmail: false,
              googleOAuthEmail: data.email,
              lastGmailSyncAt: DateTime.now(),
              gmailStatusMessage: addedCount > 0
                  ? 'Ví $walletName (${data.email})$rangeSuffix: đã đồng bộ $addedCount giao dịch mới.'
                  : 'Ví $walletName (${data.email})$rangeSuffix: đã quét ${data.emails.length} thư · không có giao dịch mới.',
            ),
          );
        },
        err: (err) async {
          final msg = err.toString().replaceFirst('Exception: ', '');
          _emit(
            _state.copyWith(
              isSyncingGmail: false,
              walletMethodErrors: {
                ..._state.walletMethodErrors,
                storageKey: msg,
              },
              gmailStatusMessage: msg,
            ),
          );
        },
      );
    } on Exception {
      _emit(
        _state.copyWith(
          gmailStatusMessage: 'Đồng bộ Gmail bị gián đoạn. Hãy thử lại.',
        ),
      );
    } finally {
      _emit(_state.copyWith(isSyncingGmail: false));
    }
  }

  Future<void> disconnectGoogleOAuth({required String walletName}) =>
      disconnectGmail(walletName: walletName, method: 'oauth');

  /// Read-only check: inspects recent emails for [walletName] without saving
  /// any transactions or marking UIDs as synced.
  Future<void> previewWalletEmails({
    required String walletName,
    String? method,
    SyncDateRange? dateRange,
  }) async {
    if (_state.isSyncingGmail) return;
    final effectiveRange =
        (dateRange ?? _state.dateRangeForWallet(walletName))?.normalized();
    final rangeLabel = effectiveRange != null
        ? 'từ ${effectiveRange.formatShort()}'
        : 'trong 30 ngày qua';
    final config = _state.configForWallet(walletName, method: method);
    if (config == null || !config.isConfigured) {
      _emit(
        _state.copyWith(
          gmailStatusMessage: 'Ví $walletName chưa kết nối Gmail.',
        ),
      );
      return;
    }
    final errKey = AutoSyncState.methodStorageKey(
      config.walletName,
      config.method,
    );

    _emit(
      _state.copyWith(
        isSyncingGmail: true,
        gmailStatusMessage:
            'Đang kiểm tra thư $walletName $rangeLabel (chế độ chỉ xem)...',
      ),
    );

    final walletBank = SupportedBankApp.resolveForWallet(walletName);
    final queryKeyword = walletBank?.name ?? walletName;
    final Result<List<RawBankEmail>, Exception> res;
    if (config.method == 'oauth') {
      final oauthRes = await _googleGmailApiService.signInAndFetch(
        maxMessages: 25,
        query: '$queryKeyword newer_than:30d',
        dateRange: effectiveRange,
        expectedEmail: config.email,
      );
      res = oauthRes.when(
        ok: (d) => Ok<List<RawBankEmail>, Exception>(d.emails),
        err: (e) => Err<List<RawBankEmail>, Exception>(e),
      );
    } else {
      res = await _emailSyncService.fetchRecentEmails(
        email: config.email,
        appPassword: config.appPassword,
        host: config.imapHost,
        daysBack: 30,
        dateRange: effectiveRange,
        maxMessages: 100,
      );
    }

    res.when(
      ok: (emails) {
        final filtered = effectiveRange == null
            ? emails
            : emails
                  .where((m) => effectiveRange.contains(m.receivedAt))
                  .toList(growable: false);
        final matched = <String>[];
        for (final mail in filtered) {
          final detected = BankEmailParser.bankForSender(mail.from);
          if (detected == null ||
              (walletBank != null &&
                  walletBank.id !=
                      SupportedBankApp.resolveForWallet(detected)?.id)) {
            continue;
          }
          final parsed = BankEmailParser.parse(mail);
          final subj = BankEmailParser.decodeMimeHeader(mail.subject);
          final d = '${mail.receivedAt.day}/${mail.receivedAt.month}';
          if (parsed != null) {
            final sign = parsed.type == CashEntryType.income ? '+' : '-';
            matched.add(
              '• [$d] $sign${CurrencyFormatter.formatVnd(parsed.amount)} · $subj',
            );
          } else {
            matched.add('• [$d] $subj (không có biến động số dư)');
          }
        }

        final summary = matched.isEmpty
            ? 'Không tìm thấy thư nào của $walletName $rangeLabel (đã quét ${filtered.length} thư).'
            : 'Tìm thấy ${matched.length} thư của $walletName $rangeLabel (chưa lưu):\n${matched.take(3).join('\n')}';

        _emit(
          _state.copyWith(
            isSyncingGmail: false,
            walletMethodErrors: {..._state.walletMethodErrors}..remove(errKey),
            gmailStatusMessage: summary,
          ),
        );
      },
      err: (err) {
        final msg = err.toString().replaceFirst('Exception: ', '');
        _emit(
          _state.copyWith(
            isSyncingGmail: false,
            walletMethodErrors: {..._state.walletMethodErrors, errKey: msg},
            gmailStatusMessage: msg,
          ),
        );
      },
    );
  }

  static String _normBank(String s) =>
      s.toLowerCase().replaceAll(' ', '').trim();

  @visibleForTesting
  Future<({CashEntry entry, bool wasDuplicate})> recordParsedTransaction(
    ParsedBankTransaction parsed, {
    required CashEntrySource source,
    DateTime? occurredAt,
    String idPrefix = 'auto',
  }) => _saveOrCompleteParsedTransaction(
    parsed,
    source: source,
    occurredAt: occurredAt,
    idPrefix: idPrefix,
  );

  Future<({double lat, double lng, String name})?>
  _captureCurrentLocation() async {
    try {
      if (await _shouldSaveLocation?.call() == false) return null;
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }
      final pos =
          await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 3),
            ),
          );
      final address = await ReverseGeocoder.reverse(pos.latitude, pos.longitude)
          .timeout(
            const Duration(seconds: 2),
            onTimeout: () =>
                ReverseGeocoder.formatCoordinates(pos.latitude, pos.longitude),
          );
      return (lat: pos.latitude, lng: pos.longitude, name: address);
    } catch (_) {
      return null;
    }
  }

  static final RegExp _balRegex = RegExp(
    r'(?:Số dư(?:\s+hiện tại|\s+cuối)?|So du(?:\s+hien tai|\s+cuoi)?|SD|Balance)[:\s]*([0-9][0-9.,]*)',
    caseSensitive: false,
  );

  static String? _extractBalanceDigits(String text) {
    final raw = _balRegex.firstMatch(text)?.group(1);
    if (raw == null) return null;
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : digits;
  }

  Future<AutoImportResult> _saveOrCompleteParsedTransaction(
    ParsedBankTransaction parsed, {
    required CashEntrySource source,
    DateTime? occurredAt,
    String idPrefix = 'auto',
    String? walletOverride,
    String? eventId,
    bool review = false,
    bool notify = true,
  }) {
    final result = _importTail.then(
      (_) => _recordImport(
        parsed,
        source: source,
        occurredAt: occurredAt,
        idPrefix: idPrefix,
        walletOverride: walletOverride,
        eventId: eventId,
        review: review,
      ),
    );
    _importTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result.then((outcome) async {
      if (notify && !outcome.wasDuplicate && !outcome.entry.isPending) {
        await _notifyTransactionDetected(
          outcome.entry,
          wasPendingCompleted: outcome.entry.id.startsWith('qr-pending-'),
        );
      }
      return outcome;
    });
  }

  Future<AutoImportResult> _recordImport(
    ParsedBankTransaction parsed, {
    required CashEntrySource source,
    required DateTime? occurredAt,
    required String idPrefix,
    required String? walletOverride,
    required String? eventId,
    required bool review,
  }) async {
    if (parsed.currencyCode != 'VND' || parsed.amount <= 0) {
      throw Exception('CashFlow chỉ tự nhập giao dịch VND hợp lệ.');
    }
    final now = parsed.transactionTime ?? occurredAt ?? DateTime.now();
    final walletName =
        walletOverride ??
        BankNotificationParser.resolveWalletName(
          parsed.bankName,
          categoryTagRepository?.currentWallets.map((w) => w.name) ?? const [],
        );
    final wallet = categoryTagRepository?.currentWallets
        .where((wallet) => _normBank(wallet.name) == _normBank(walletName))
        .firstOrNull;
    final walletKey = wallet?.id ?? _normBank(walletName);
    final repository = _repository;
    final durable = repository is AutoImportRepository
        ? repository as AutoImportRepository
        : null;
    final existingRes =
        await (durable?.fetchAutoImportCandidates(
              walletName: walletName,
              occurredAt: now,
            ) ??
            repository.fetchEntries());
    final entries = existingRes.when(
      ok: (value) => value,
      err: (error) => throw error,
    );
    final reference =
        parsed.reference ??
        BankNotificationParser.extractReference(parsed.rawMessage);
    final nearby = entries.where(
      (e) => _normBank(e.walletName) == _normBank(walletName),
    );
    final account =
        parsed.accountLastFour ??
        BankNotificationParser.extractAccountLastFour(parsed.rawMessage);
    bool sameAccount(CashEntry existing) {
      final lastFour = BankNotificationParser.extractAccountLastFour(
        existing.note ?? '',
      );
      return account == null || lastFour == null || lastFour == account;
    }

    final incomingPkg = idPrefix == 'gmail_push' ? 'com.google.android.gm' : '';
    final duplicates = nearby.where((e) {
      if (e.isPending || e.source == CashEntrySource.manual) return false;
      if (e.amount != parsed.amount || e.type != parsed.type) return false;
      if (e.occurredAt.difference(now).abs() > const Duration(minutes: 15)) {
        return false;
      }
      if (!sameAccount(e)) return false;

      final existingRef = BankNotificationParser.extractReference(e.note ?? '');
      if (reference != null && existingRef != null) {
        return reference == existingRef;
      }

      final existingBal = _extractBalanceDigits(e.note ?? '');
      final incomingBal = _extractBalanceDigits(parsed.rawMessage);
      if (existingBal != null && incomingBal != null) {
        return existingBal == incomingBal;
      }

      // Cross-source (e.g. Timo app push + Gmail push/IMAP) within 5 minutes
      // with matching bank, amount, type, and no conflicting reference is the
      // same transaction.
      final isCrossSource =
          e.source != source ||
          (incomingPkg == 'com.google.android.gm' &&
              !(e.note ?? '').contains('Gmail'));
      if (isCrossSource &&
          e.occurredAt.difference(now).abs() <= const Duration(minutes: 5)) {
        return true;
      }
      return false;
    });
    final duplicate = duplicates.length == 1 ? duplicates.single : null;
    final qrDrafts = nearby.where((e) {
      if (review || !e.isPending || e.source != CashEntrySource.vietQr) {
        return false;
      }
      final elapsed = now.difference(e.occurredAt);
      return e.type == CashEntryType.expense &&
          parsed.type == CashEntryType.expense &&
          e.amount == parsed.amount &&
          !elapsed.isNegative &&
          elapsed <= const Duration(minutes: 15);
    });
    final reviewDrafts = nearby.where((e) {
      if (review || !e.isPending || e.source == CashEntrySource.vietQr) {
        return false;
      }
      return e.type == parsed.type &&
          e.amount == parsed.amount &&
          e.occurredAt.difference(now).abs() <= const Duration(minutes: 5) &&
          sameAccount(e);
    });
    final draft = duplicate == null
        ? (qrDrafts.length == 1
              ? qrDrafts.single
              : (qrDrafts.isEmpty && reviewDrafts.length == 1
                    ? reviewDrafts.single
                    : null))
        : null;
    final ambiguous = nearby.any(
      (e) =>
          !e.isPending &&
          (e.source != source ||
              (source == CashEntrySource.gmail &&
                  !e.id.startsWith('$idPrefix-'))) &&
          e.type == parsed.type &&
          e.amount == parsed.amount &&
          e.occurredAt.difference(now).abs() < const Duration(minutes: 15) &&
          (reference == null ||
              BankNotificationParser.extractReference(e.note ?? '') == null),
    );
    final needsReview =
        review ||
        (source == CashEntrySource.gmail &&
            eventId != null &&
            duplicate == null &&
            (ambiguous || qrDrafts.length > 1));
    final completesDraft = draft != null && !needsReview;
    final title = parsed.note?.trim();
    final entryTitle = title == null || title.isEmpty ? parsed.bankName : title;
    final resolvedCategory =
        learnedCategoryService?.suggestCategory(
          title: entryTitle,
          note: parsed.note,
          raw: parsed.rawMessage,
        ) ??
        parsed.suggestedCategory;
    final hasDraftLocation =
        completesDraft && draft.latitude != null && draft.longitude != null;
    final loc = (duplicate != null || hasDraftLocation)
        ? null
        : await _captureCurrentLocation();
    final savedAt = DateTime.now().microsecondsSinceEpoch;
    final entry =
        (completesDraft ? draft : null)?.copyWith(
          title: entryTitle,
          category: resolvedCategory,
          occurredAt: now,
          note: parsed.rawMessage,
          latitude: draft?.latitude ?? loc?.lat,
          longitude: draft?.longitude ?? loc?.lng,
          locationName: draft?.locationName ?? loc?.name,
          source: source,
          isPending: false,
        ) ??
        CashEntry(
          id: '$idPrefix-$savedAt-${_entrySeq++}',
          title: entryTitle,
          amount: parsed.amount,
          type: parsed.type,
          category: resolvedCategory,
          occurredAt: now,
          walletName: walletName,
          note: parsed.rawMessage,
          latitude: loc?.lat,
          longitude: loc?.lng,
          locationName: loc?.name,
          source: source,
          isPending: needsReview,
        );
    final keys = [
      if (eventId != null) jsonEncode(['source', eventId]),
      if (reference != null && !needsReview)
        jsonEncode([
          'ref',
          SupportedBankApp.resolveForWallet(parsed.bankName)?.id ??
              _normBank(parsed.bankName),
          walletKey,
          account,
          reference,
          parsed.amount,
          parsed.type.name,
        ]),
    ];
    if (durable != null) {
      final saved = await durable.commitAutoImport(
        entry: entry,
        eventKeys: keys,
        duplicate: duplicate,
        completesDraft: completesDraft,
      );
      return saved.when(ok: (value) => value, err: (error) => throw error);
    }
    if (duplicate != null || keys.any(_seenEvents.contains)) {
      return (entry: duplicate ?? entry, wasDuplicate: true);
    }
    final written = await (completesDraft
        ? repository.updateEntry(entry)
        : repository.addEntry(entry));
    written.when(ok: (_) {}, err: (error) => throw error);
    _seenEvents.addAll(keys);
    return (entry: entry, wasDuplicate: false);
  }

  Future<List<CashEntry>> pendingImportReviews() async {
    final result = await _repository.fetchEntries();
    return result.when(
      ok: (entries) => entries
          .where(
            (entry) =>
                entry.isPending && entry.source != CashEntrySource.vietQr,
          )
          .toList(),
      err: (error) => throw error,
    );
  }

  List<String> get reviewWallets =>
      categoryTagRepository?.currentWallets
          .map((wallet) => wallet.name)
          .toList() ??
      const [];

  Future<void> resolveImportReview(
    CashEntry entry, {
    required bool accept,
    String? walletName,
  }) async {
    final result = await (accept
        ? _repository.updateEntry(
            entry.copyWith(isPending: false, walletName: walletName),
          )
        : _repository.deleteEntry(entry.id));
    result.when(ok: (_) {}, err: (error) => throw error);
    await refreshWidgetSnapshot();
  }

  Future<void> _notifyTransactionDetected(
    CashEntry entry, {
    required bool wasPendingCompleted,
  }) async {
    final formatted = CurrencyFormatter.formatVnd(entry.amount);
    final sign = entry.type == CashEntryType.income ? '+' : '-';
    final title = _hideAmounts?.call() == true
        ? 'CashFlow · Giao dịch mới'
        : wasPendingCompleted
        ? 'CashFlow · Giao dịch VietQR đã hoàn tất'
        : (entry.type == CashEntryType.income
              ? 'CashFlow · Đã ghi nhận tiền vào $sign$formatted'
              : 'CashFlow · Đã ghi nhận chi tiêu $sign$formatted');
    final body = _hideAmounts?.call() == true
        ? 'Mở ứng dụng để xem chi tiết.'
        : wasPendingCompleted
        ? '$sign$formatted · Ví ${entry.walletName} (${entry.title})'
        : 'Ví ${entry.walletName} · ${entry.title}';
    await _bridge.showLocalNotification(
      title: title,
      body: body,
      entryId: entry.id,
    );
  }

  Future<void> _handleIncomingNotification(
    RawBankNotification item, {
    bool refresh = true,
  }) async {
    final parsed = BankNotificationParser.parse(
      packageOrSource: item.packageName,
      title: item.title,
      body: item.body,
      requireKnownPackage: true,
      customPackages: _state.customPackages,
    );
    if (parsed == null) {
      if (item.packageName != 'com.google.android.gm' &&
          BankNotificationParser.isKnownBankPackage(
            item.packageName,
            customPackages: _state.customPackages,
          ) &&
          BankNotificationParser.isAmountlessBalanceAlert(
            item.title,
            item.body,
          )) {
        _emit(
          _state.copyWith(
            statusMessage: 'Ngân hàng báo biến động nhưng không có số tiền. Kiểm tra email hoặc lịch sử giao dịch.',
          ),
        );
      }
      if (!BankNotificationParser.isKnownBankPackage(
        item.packageName,
        customPackages: _state.customPackages,
      )) {
        final candidate = BankNotificationParser.parse(
          packageOrSource: item.packageName,
          title: item.title,
          body: item.body,
        );
        if (candidate != null) {
          final updated = [
            item,
            ..._state.unmatchedNotifications.where(
              (n) => n.packageName != item.packageName,
            ),
          ].take(8).toList();
          _emit(_state.copyWith(unmatchedNotifications: updated));
        }
      }
      return;
    }

    if (parsed.currencyCode != 'VND') return;
    final linked = _state.customPackages[item.packageName];
    final bank = SupportedBankApp.resolveForWallet(parsed.bankName);
    final bankWallets = bank == null
        ? const <String>[]
        : categoryTagRepository?.currentWallets
                  .where(
                    (wallet) =>
                        SupportedBankApp.resolveForWallet(wallet.name)?.id ==
                        bank.id,
                  )
                  .map((wallet) => wallet.name)
                  .toList() ??
              const <String>[];
    final isGmailPush = item.packageName == 'com.google.android.gm';
    final isTruncatedGmailPreview =
        isGmailPush &&
        parsed.balance == null &&
        parsed.transactionTime == null &&
        parsed.reference == null;
    final result = await _saveOrCompleteParsedTransaction(
      parsed,
      source: isGmailPush ? CashEntrySource.gmail : CashEntrySource.bankNotification,
      occurredAt: item.receivedAt,
      eventId: item.eventId,
      idPrefix: isGmailPush ? 'gmail_push' : 'auto',
      walletOverride:
          linked ?? (bankWallets.length == 1 ? bankWallets.single : null),
      review:
          isTruncatedGmailPreview || (linked == null && bankWallets.length > 1),
    );

    if (result.wasDuplicate) return;

    if (refresh) await refreshWidgetSnapshot();
    _emit(
      _state.copyWith(
        lastParsedPreview: parsed,
        lastCompletedPendingEntry:
            !result.entry.isPending && result.entry.id.startsWith('qr-pending-')
            ? result.entry
            : null,
        statusMessage: result.entry.isPending
            ? 'Có giao dịch mới cần duyệt.'
            : 'Đã tự động ghi nhận giao dịch từ ${parsed.bankName}.',
      ),
    );
  }

  Future<void> _saveCaptureConfiguration(
    bool enabled,
    Map<String, String> custom,
  ) => _bridge.saveCaptureConfiguration(
    enabled,
    custom,
    knownPackages: BankNotificationParser.packageToBank.keys.toList(
      growable: false,
    ),
  );

  Future<void> linkCustomPackage(String packageName, String walletName) async {
    final pkg = packageName.trim();
    final wallet = walletName.trim();
    if (pkg.isEmpty || wallet.isEmpty) return;

    BankNotificationParser.customPackageToBank[pkg] = wallet;
    final nextMap = {..._state.customPackages, pkg: wallet};
    final pendingItem = _state.unmatchedNotifications
        .where((n) => n.packageName == pkg)
        .firstOrNull;
    final nextUnmatched = _state.unmatchedNotifications
        .where((n) => n.packageName != pkg)
        .toList();

    _emit(
      _state.copyWith(
        customPackages: nextMap,
        unmatchedNotifications: nextUnmatched,
        statusMessage: 'Đã liên kết $pkg → ví $wallet.',
      ),
    );

    await _saveCaptureConfiguration(
      _state.notificationListenerEnabled,
      nextMap,
    );
    if (pendingItem != null) {
      await _handleIncomingNotification(pendingItem);
    }
  }

  Future<void> unlinkCustomPackage(String packageName) async {
    BankNotificationParser.customPackageToBank.remove(packageName);
    final nextMap = {..._state.customPackages}..remove(packageName);
    _emit(
      _state.copyWith(
        customPackages: nextMap,
        statusMessage: 'Đã gỡ liên kết $packageName.',
      ),
    );
    await _saveCaptureConfiguration(
      _state.notificationListenerEnabled,
      nextMap,
    );
  }

  Future<void> toggleNotificationListener(bool enabled) async {
    await _saveCaptureConfiguration(enabled, _state.customPackages);
    _emit(
      _state.copyWith(
        notificationListenerEnabled: enabled,
        statusMessage: enabled
            ? 'Đã bật lắng nghe thông báo biến động số dư (Android).'
            : 'Đã tắt lắng nghe thông báo ngân hàng.',
      ),
    );
    if (enabled) await startListeningNotifications();
  }

  void selectBankApp(SupportedBankApp app) {
    _emit(_state.copyWith(selectedBankApp: app));
  }

  VietQrPayload? prepareQrPayment(String rawQr) {
    final parsed = VietQrParser.parse(rawQr);
    if (parsed == null) {
      _emit(_state.copyWith(statusMessage: 'Mã QR không đúng chuẩn VietQR.'));
      return null;
    }
    _emit(
      _state.copyWith(
        pendingQrPayload: parsed,
        statusMessage:
            'Sẵn sàng mở ${state.selectedBankApp.name} qua Deep Link.',
      ),
    );
    return parsed;
  }

  Future<CashEntry> createPendingQrEntry({
    required String title,
    required int amount,
    required String walletName,
    String? note,
  }) async {
    final now = DateTime.now();
    final loc = await _captureCurrentLocation();
    final entry = CashEntry(
      id: 'qr-pending-${now.microsecondsSinceEpoch}',
      title: title,
      amount: amount,
      type: CashEntryType.expense,
      category: 'Other',
      occurredAt: now,
      walletName: walletName,
      note: note ?? 'Chờ xác nhận giao dịch VietQR',
      latitude: loc?.lat,
      longitude: loc?.lng,
      locationName: loc?.name,
      source: CashEntrySource.vietQr,
      isPending: true,
    );
    final result = await _repository.addEntry(entry);
    result.when(ok: (_) {}, err: (error) => throw error);
    await refreshWidgetSnapshot();
    return entry;
  }

  Future<void> completePendingQrEntry(
    CashEntry entry, {
    List<String> mediaPaths = const [],
    int? amount,
    CashEntryType? type,
    String? title,
  }) async {
    final mergedMedia = <String>[
      ...entry.photoPaths,
      for (final p in mediaPaths)
        if (!entry.photoPaths.contains(p)) p,
    ];
    final hasLocation = entry.latitude != null && entry.longitude != null;
    final loc = hasLocation ? null : await _captureCurrentLocation();
    final updated = entry.copyWith(
      title: title ?? entry.title,
      amount: amount ?? entry.amount,
      type: type ?? entry.type,
      photoPaths: List<String>.unmodifiable(mergedMedia),
      latitude: entry.latitude ?? loc?.lat,
      longitude: entry.longitude ?? loc?.lng,
      locationName: entry.locationName ?? loc?.name,
      isPending: false,
    );
    final result = await _repository.updateEntry(updated);
    result.when(ok: (_) {}, err: (error) => throw error);
    await refreshWidgetSnapshot();
    _emit(
      _state.copyWith(
        clearPendingQr: true,
        statusMessage: 'Đã hoàn thành giao dịch VietQR.',
      ),
    );
  }

  Future<void> confirmPendingQrTransaction({
    required String title,
    required int amount,
    required String category,
    CashEntryType type = CashEntryType.expense,
    String? walletName,
  }) async {
    final now = DateTime.now();
    final loc = await _captureCurrentLocation();
    final entry = CashEntry(
      id: 'qr-${now.microsecondsSinceEpoch}',
      title: title,
      amount: amount,
      type: type,
      category: category,
      occurredAt: now,
      walletName: walletName ?? _state.selectedBankApp.name,
      note: _state.pendingQrPayload?.description ?? 'Thanh toán VietQR',
      latitude: loc?.lat,
      longitude: loc?.lng,
      locationName: loc?.name,
      source: CashEntrySource.vietQr,
    );
    final result = await _repository.addEntry(entry);
    result.when(ok: (_) {}, err: (error) => throw error);
    await refreshWidgetSnapshot();
    _emit(
      _state.copyWith(
        clearPendingQr: true,
        statusMessage: 'Đã lưu giao dịch VietQR vào CashFlow.',
      ),
    );
  }

  Future<void> simulateBankNotification({
    required String packageOrSource,
    required String title,
    required String body,
    bool autoSave = true,
  }) async {
    final parsed = BankNotificationParser.parse(
      packageOrSource: packageOrSource,
      title: title,
      body: body,
    );
    if (parsed == null) {
      _emit(
        _state.copyWith(
          clearPreview: true,
          statusMessage: 'Không tách được số tiền từ thông báo này.',
        ),
      );
      return;
    }
    _emit(
      _state.copyWith(
        lastParsedPreview: parsed,
        statusMessage:
            'Đã phân tích mẫu. Xem kết quả trước khi dùng để tự động ghi sổ.',
      ),
    );
    if (autoSave && parsed.currencyCode == 'VND') {
      try {
        await _saveOrCompleteParsedTransaction(
          parsed,
          source: CashEntrySource.bankNotification,
          notify: false,
        );
      } on Exception {
        _emit(_state.copyWith(statusMessage: 'Không lưu được giao dịch thử.'));
        return;
      }
      await refreshWidgetSnapshot();
      _emit(
        _state.copyWith(
          lastParsedPreview: parsed,
          statusMessage: 'Đã tự động ghi nhận giao dịch từ ${parsed.bankName}.',
        ),
      );
    }
  }

  void _emit(AutoSyncState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}
