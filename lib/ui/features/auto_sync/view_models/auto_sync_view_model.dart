import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/core/utils/home_widget_snapshot.dart';
import 'package:cash_flow/core/utils/vietqr_parser.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/domain/repositories/budget_repository.dart';
import 'package:cash_flow/domain/repositories/cash_entry_repository.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';

@immutable
class AutoSyncState {
  const AutoSyncState({
    this.notificationListenerEnabled = true,
    this.notificationPermissionGranted = false,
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
  });

  final bool notificationListenerEnabled;
  final bool notificationPermissionGranted;
  final SupportedBankApp selectedBankApp;
  final VietQrPayload? pendingQrPayload;
  final ParsedBankTransaction? lastParsedPreview;
  final HomeWidgetSnapshot widgetSnapshot;
  final String? statusMessage;
  final Map<String, String> customPackages;
  final List<RawBankNotification> unmatchedNotifications;

  AutoSyncState copyWith({
    bool? notificationListenerEnabled,
    bool? notificationPermissionGranted,
    SupportedBankApp? selectedBankApp,
    VietQrPayload? pendingQrPayload,
    bool clearPendingQr = false,
    ParsedBankTransaction? lastParsedPreview,
    HomeWidgetSnapshot? widgetSnapshot,
    String? statusMessage,
    bool clearStatus = false,
    Map<String, String>? customPackages,
    List<RawBankNotification>? unmatchedNotifications,
  }) {
    return AutoSyncState(
      notificationListenerEnabled:
          notificationListenerEnabled ?? this.notificationListenerEnabled,
      notificationPermissionGranted:
          notificationPermissionGranted ?? this.notificationPermissionGranted,
      selectedBankApp: selectedBankApp ?? this.selectedBankApp,
      pendingQrPayload: clearPendingQr
          ? null
          : (pendingQrPayload ?? this.pendingQrPayload),
      lastParsedPreview: lastParsedPreview ?? this.lastParsedPreview,
      widgetSnapshot: widgetSnapshot ?? this.widgetSnapshot,
      statusMessage:
          clearStatus ? null : (statusMessage ?? this.statusMessage),
      customPackages: customPackages ?? this.customPackages,
      unmatchedNotifications:
          unmatchedNotifications ?? this.unmatchedNotifications,
    );
  }
}

class AutoSyncViewModel extends ChangeNotifier {
  AutoSyncViewModel({
    required this._repository,
    required this._budgetRepository,
    this.categoryTagRepository,
    BankNotificationBridge? notificationBridge,
  }) : _bridge = notificationBridge ?? BankNotificationBridge();

  final CashEntryRepository _repository;
  final BudgetRepository _budgetRepository;
  final CategoryTagRepository? categoryTagRepository;
  final BankNotificationBridge _bridge;
  final Map<String, DateTime> _recentSignatures = {};
  StreamSubscription<RawBankNotification>? _subscription;

  AutoSyncState _state = const AutoSyncState();
  AutoSyncState get state => _state;

  Future<void> refreshWidgetSnapshot() async {
    final entriesRes = await _repository.fetchEntries();
    final budgetsRes = await _budgetRepository.fetchBudgets();
    entriesRes.when(
      ok: (entries) {
        budgetsRes.when(
          ok: (budgets) {
            _emit(
              _state.copyWith(
                widgetSnapshot: HomeWidgetSnapshot.fromData(
                  entries: entries,
                  budgets: budgets,
                ),
              ),
            );
          },
          err: (_) {},
        );
      },
      err: (_) {},
    );
  }

  Future<void> checkNotificationPermission() async {
    final granted = await _bridge.isPermissionGranted();
    _emit(_state.copyWith(notificationPermissionGranted: granted));
  }

  Future<void> openNotificationPermissionSettings() async {
    await _bridge.openNotificationSettings();
  }

  Future<void> startListeningNotifications() async {
    await checkNotificationPermission();
    final pending = await _bridge.drainPending();
    for (final item in pending) {
      if (_state.notificationListenerEnabled) {
        await _handleIncomingNotification(item);
      }
    }
    _subscription ??= _bridge.notifications.listen((item) {
      if (_state.notificationListenerEnabled) {
        _handleIncomingNotification(item);
      }
    });
  }

  Future<void> _handleIncomingNotification(RawBankNotification item) async {
    final parsed = BankNotificationParser.parse(
      packageOrSource: item.packageName,
      title: item.title,
      body: item.body,
      requireKnownPackage: true,
      customPackages: _state.customPackages,
    );
    if (parsed == null) {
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

    final now = DateTime.now();
    final signature =
        '${parsed.bankName}|${parsed.amount}|${parsed.type.name}|${parsed.rawMessage}';
    _recentSignatures.removeWhere(
      (_, ts) => now.difference(ts) > const Duration(seconds: 60),
    );
    if (_recentSignatures.containsKey(signature)) return;
    _recentSignatures[signature] = now;

    final entryTitle = (parsed.note != null &&
            parsed.note!.isNotEmpty &&
            parsed.note != parsed.bankName)
        ? '${parsed.bankName} · ${parsed.note}'
        : '${parsed.bankName} Auto';

    final walletName = BankNotificationParser.resolveWalletName(
      parsed.bankName,
      categoryTagRepository?.currentWallets.map((w) => w.name) ?? const [],
    );

    await _repository.addEntry(
      CashEntry(
        id: 'auto-${now.microsecondsSinceEpoch}',
        title: entryTitle,
        amount: parsed.amount,
        type: parsed.type,
        category: parsed.suggestedCategory,
        occurredAt: now,
        walletName: walletName,
        note: parsed.rawMessage,
        source: CashEntrySource.bankNotification,
      ),
    );
    await refreshWidgetSnapshot();
    _emit(
      _state.copyWith(
        lastParsedPreview: parsed,
        statusMessage: 'Đã tự động ghi nhận giao dịch từ ${parsed.bankName}.',
      ),
    );
  }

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

    if (pendingItem != null) {
      await _handleIncomingNotification(pendingItem);
    }
  }

  void unlinkCustomPackage(String packageName) {
    BankNotificationParser.customPackageToBank.remove(packageName);
    final nextMap = {..._state.customPackages}..remove(packageName);
    _emit(
      _state.copyWith(
        customPackages: nextMap,
        statusMessage: 'Đã gỡ liên kết $packageName.',
      ),
    );
  }

  void toggleNotificationListener(bool enabled) {
    _emit(
      _state.copyWith(
        notificationListenerEnabled: enabled,
        statusMessage: enabled
            ? 'Đã bật lắng nghe thông báo biến động số dư (Android).'
            : 'Đã tắt lắng nghe thông báo ngân hàng.',
      ),
    );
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

  Future<void> confirmPendingQrTransaction({
    required String title,
    required int amount,
    required String category,
  }) async {
    final now = DateTime.now();
    final entry = CashEntry(
      id: 'qr-${now.microsecondsSinceEpoch}',
      title: title,
      amount: amount,
      type: CashEntryType.expense,
      category: category,
      occurredAt: now,
      walletName: _state.selectedBankApp.name,
      note: _state.pendingQrPayload?.description ?? 'Thanh toán VietQR',
      latitude: 10.7769,
      longitude: 106.7009,
      locationName: 'Vị trí QR hiện tại',
      source: CashEntrySource.vietQr,
    );
    await _repository.addEntry(entry);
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
          statusMessage: 'Không tách được số tiền từ thông báo này.',
        ),
      );
      return;
    }
    _emit(_state.copyWith(lastParsedPreview: parsed));
    if (autoSave) {
      final now = DateTime.now();
      final entryTitle = (parsed.note != null &&
              parsed.note!.isNotEmpty &&
              parsed.note != parsed.bankName)
          ? '${parsed.bankName} · ${parsed.note}'
          : '${parsed.bankName} Auto';
      final walletName = BankNotificationParser.resolveWalletName(
        parsed.bankName,
        categoryTagRepository?.currentWallets.map((w) => w.name) ?? const [],
      );
      await _repository.addEntry(
        CashEntry(
          id: 'auto-${now.microsecondsSinceEpoch}',
          title: entryTitle,
          amount: parsed.amount,
          type: parsed.type,
          category: parsed.suggestedCategory,
          occurredAt: now,
          walletName: walletName,
          note: parsed.rawMessage,
          source: CashEntrySource.bankNotification,
        ),
      );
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
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
