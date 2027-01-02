import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/app/di/app_dependencies.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/core/utils/natural_transaction_parser.dart';
import 'package:cash_flow/data/services/app_update_service.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/dashboard_mascot.dart';
import 'package:cash_flow/ui/features/analytics/views/analytics_screen.dart';
import 'package:cash_flow/ui/features/auto_sync/views/auto_sync_screen.dart';
import 'package:cash_flow/ui/features/auto_sync/views/vietqr_scanner_screen.dart';
import 'package:cash_flow/ui/features/dashboard/views/dashboard_screen.dart';
import 'package:cash_flow/ui/features/onboarding/views/splash_screen.dart';
import 'package:cash_flow/ui/features/settings/views/settings_wallets_screen.dart';
import 'package:cash_flow/ui/features/settings/views/widgets/app_update_dialog.dart';
import 'package:cash_flow/ui/features/shell/views/widgets/cashflow_bottom_nav.dart';
import 'package:cash_flow/ui/features/debt/views/debt_book_screen.dart';
import 'package:cash_flow/ui/features/debt/views/debt_detail_sheet.dart';
import 'package:cash_flow/ui/features/debt/views/debt_form_sheet.dart';
import 'package:cash_flow/domain/models/debt.dart';
import 'package:cash_flow/ui/features/transfer/views/transfer_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/transactions_map_screen.dart';
import 'package:cash_flow/ui/features/transactions/views/transactions_screen.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/organisms/oc_reaction.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;
  final _visitedTabs = <int>{0};
  StreamSubscription<void>? _entriesSub;
  StreamSubscription<String>? _notificationTapSub;
  StreamSubscription<String>? _widgetActionSub;
  String? _lastTappedEntryId;
  DateTime? _lastTappedEntryAt;
  Timer? _refreshTimer;
  bool _refreshInProgress = false;
  bool _refreshPending = false;
  late bool _showSplash = !_isWidgetTest;
  bool _locked = false;
  bool _authenticating = false;
  bool _voiceQuickInProgress = false;

  /// A tapped debt reminder, kept until the lock screen has had its say.
  bool _debtsRequested = false;
  bool _privacyLoaded = false;
  bool _checkedAppUpdate = false;
  DateTime? _backgroundedAt;
  ({OcMotion motion, String message})? _queuedReaction;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _entriesSub = widget.dependencies.cashEntryRepository.onChanged.listen((_) {
      _scheduleRealtimeRefresh();
    });
    _notificationTapSub = widget
        .dependencies
        .autoSyncViewModel
        .tappedTransactionIds
        .listen(_openTransactionDetailById);
    _widgetActionSub = widget
        .dependencies
        .autoSyncViewModel
        .widgetActions
        .listen(_handleWidgetAction);
    Future.microtask(() async {
      await Future.wait([
        _loadStartupPrivacy(),
        widget.dependencies.dashboardViewModel.refreshBudget(),
        widget.dependencies.categoryTagRepository.fetchCategories(),
        widget.dependencies.categoryTagRepository.fetchTags(),
        widget.dependencies.categoryTagRepository.fetchWallets(),
      ]);
      if (!mounted) return;
      await widget.dependencies.autoSyncViewModel.startListeningNotifications();
      unawaited(
        widget.dependencies.autoSyncViewModel.refreshWidgetSnapshot(),
      );
      final tappedId = await widget.dependencies.autoSyncViewModel
          .consumeTappedTransactionId();
      if (tappedId != null && mounted) {
        await _openTransactionDetailById(tappedId);
      }
      final widgetAction = await widget.dependencies.autoSyncViewModel
          .consumeWidgetAction();
      if (widgetAction != null && mounted) {
        _handleWidgetAction(widgetAction);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode the first screen's artwork while the splash is still up.
    for (final asset in [
      CashFlowHeader.brandAsset,
      for (final mood in BudgetMood.values) mood.pose.asset,
      OcPose.moodHidden.asset,
    ]) {
      unawaited(precacheImage(AssetImage(asset), context));
    }
  }

  Future<void> _loadStartupPrivacy() async {
    await Future.wait([
      widget.dependencies.settingsViewModel.load(),
      widget.dependencies.learnedCategoryService.load(),
      _applyDueRecurring(),
    ]);
    if (!mounted) return;
    final settings = widget.dependencies.settingsViewModel.state;
    widget.dependencies.dashboardViewModel.applyLaunchPrivacy(
      settings.hideAmountOnLaunch,
    );
    if (settings.biometricLockEnabled && !_isWidgetTest) {
      setState(() => _locked = true);
      unawaited(_authenticateBiometric());
    }
    _privacyLoaded = true;
    _openRequestedDebts();
    unawaited(widget.dependencies.debtViewModel.load());
    unawaited(_celebrateLastMonth());
  }

  Future<void> _applyDueRecurring() async {
    final created = await widget.dependencies.templateService.applyDueRecurring(
      widget.dependencies.cashEntryRepository,
    );
    if (created == 0 || !mounted) return;
    _react(OcMotion.recurring, 'Đã ghi $created khoản định kỳ');
  }

  /// Shows a startup reaction, or keeps the latest one until the splash and
  /// the lock screen are out of the way.
  void _react(OcMotion motion, String message) {
    if (_showSplash || _locked) {
      _queuedReaction = (motion: motion, message: message);
    } else {
      OcReaction.show(context, motion, message: message);
    }
  }

  void _flushReaction() {
    final queued = _queuedReaction;
    if (queued == null || _showSplash || _locked) return;
    _queuedReaction = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      OcReaction.show(context, queued.motion, message: queued.message);
    });
  }

  Future<void> _celebrateLastMonth() async {
    await widget.dependencies.dashboardViewModel.refreshBudget();
    final earned = await widget.dependencies.settingsViewModel
        .claimBudgetCelebration(
          widget.dependencies.dashboardViewModel.state.monthlyBudget,
        );
    if (!earned || !mounted) return;
    _react(OcMotion.celebrate, 'Tháng trước bạn giữ đúng hạn mức!');
  }

  Future<void> _maybeCheckForAppUpdate() async {
    // Skip auto-popup in debug builds; CI computes patch versions dynamically,
    // so local pubspec.yaml lags behind GitHub releases. Manual check in Settings still works.
    if (_checkedAppUpdate || _isWidgetTest || kDebugMode) return;
    _checkedAppUpdate = true;

    final result = await widget.dependencies.appUpdateService.checkForUpdate();
    if (!mounted) return;
    if (result case Ok<UpdateCheckResult, Exception>(:final value)) {
      if (!value.hasUpdate || value.latestRelease == null) return;
      // Wait briefly if biometric lock is currently active.
      while (mounted && (_showSplash || _locked)) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
      if (!mounted) return;
      await AppUpdateDialog.show(
        context,
        currentInfo: value.currentInfo,
        release: value.latestRelease!,
        updateService: widget.dependencies.appUpdateService,
        backupService: widget.dependencies.databaseBackupService,
      );
    }
  }

  Future<void> _authenticateBiometric() async {
    if (_authenticating || !_locked || _isWidgetTest) return;
    _authenticating = true;
    try {
      final auth = LocalAuthentication();
      final supported = await auth.isDeviceSupported();
      if (!supported) {
        if (mounted) setState(() => _locked = false);
        _openRequestedDebts();
        return;
      }
      final ok = await auth.authenticate(
        localizedReason: 'Xác thực để mở khóa CashFlow',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (ok && mounted) {
        setState(() => _locked = false);
        _queuedReaction ??= (
          motion: OcMotion.unlock,
          message: 'Chào bạn trở lại',
        );
        _flushReaction();
        _openRequestedDebts();
      }
    } catch (_) {
      // Keep lock overlay active so user can retry manually.
    } finally {
      _authenticating = false;
    }
  }

  void _scheduleRealtimeRefresh() {
    if (!mounted) return;
    _refreshPending = true;
    if (_refreshInProgress || _refreshTimer != null) return;
    _refreshTimer = Timer(AppDurations.fast, () {
      _refreshTimer = null;
      unawaited(_refreshLedgerViews());
    });
  }

  Future<void> _refreshLedgerViews() async {
    if (!mounted) return;
    _refreshPending = false;
    _refreshInProgress = true;
    try {
      await Future.wait([
        widget.dependencies.dashboardViewModel.load(),
        widget.dependencies.transactionsViewModel.load(),
        widget.dependencies.analyticsViewModel.refreshEntries(),
        widget.dependencies.settingsViewModel.refreshEntries(),
        widget.dependencies.autoSyncViewModel.refreshWidgetSnapshot(),
      ]);
    } finally {
      _refreshInProgress = false;
      if (_refreshPending) _scheduleRealtimeRefresh();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _backgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _backgroundedAt;
      _backgroundedAt = null;
      if (!_isWidgetTest &&
          widget.dependencies.settingsViewModel.state.biometricLockEnabled &&
          pausedAt != null &&
          DateTime.now().difference(pausedAt) > const Duration(seconds: 15)) {
        setState(() => _locked = true);
        unawaited(_authenticateBiometric());
      }
      _openRequestedDebts();
      widget.dependencies.autoSyncViewModel.startListeningNotifications();
      unawaited(_applyDueRecurring());
      widget.dependencies.autoSyncViewModel.consumeTappedTransactionId().then((
        id,
      ) {
        if (id != null && mounted) {
          _openTransactionDetailById(id);
        }
      });
      widget.dependencies.autoSyncViewModel.consumeWidgetAction().then((
        action,
      ) {
        if (action != null && mounted) {
          _handleWidgetAction(action);
        }
      });
    }
  }

  Future<void> _openTransactionDetailById(String entryId) async {
    if (!mounted) return;
    final now = DateTime.now();
    if (_lastTappedEntryId == entryId &&
        _lastTappedEntryAt != null &&
        now.difference(_lastTappedEntryAt!) < const Duration(seconds: 2)) {
      return;
    }
    _lastTappedEntryId = entryId;
    _lastTappedEntryAt = now;
    final res = await widget.dependencies.cashEntryRepository.fetchEntries();
    if (!mounted) return;
    final entries = res.when(
      ok: (list) => list,
      err: (_) => const <CashEntry>[],
    );
    final entry = entries.where((e) => e.id == entryId).firstOrNull;
    if (entry == null) return;
    if (_showSplash) {
      setState(() => _showSplash = false);
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => TransactionDetailSheet(
        entry: entry,
        onEdit: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: false,
          builder: (_) => AddTransactionSheet(
            initialEntry: entry,
            onSave: widget.dependencies.transactionsViewModel.updateEntry,
            categoryTagRepository: widget.dependencies.categoryTagRepository,
          ),
        ),
        onDelete: () =>
            widget.dependencies.transactionsViewModel.deleteEntry(entry.id),
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _entriesSub?.cancel();
    _notificationTapSub?.cancel();
    _widgetActionSub?.cancel();
    super.dispose();
  }

  void _handleWidgetAction(String action) {
    if (!mounted) return;
    if (_showSplash) {
      setState(() => _showSplash = false);
    }
    switch (action) {
      case 'open_qr':
        _openQrScanner();
      case 'open_add':
        _openManualAddSheet();
      case 'open_voice_quick':
        unawaited(_openVoiceQuickAdd());
      case 'open_transactions':
        _onSelectTab(1);
      case 'open_dashboard':
        _onSelectTab(0);
      case 'open_debts':
        _debtsRequested = true;
        _openRequestedDebts();
    }
  }

  void _openRequestedDebts() {
    final ready = _privacyLoaded && !_locked && _backgroundedAt == null;
    if (!_debtsRequested || !ready || !mounted) return;
    _debtsRequested = false;
    Navigator.of(context).popUntil((route) => route.isFirst);
    _openDebts();
  }

  void _openDebts({DebtDirection? direction}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DebtBookScreen(
          viewModel: widget.dependencies.debtViewModel,
          settingsViewModel: widget.dependencies.settingsViewModel,
          categoryTagRepository: widget.dependencies.categoryTagRepository,
          initialDirection: direction,
        ),
      ),
    );
  }

  Future<void> _openDebt(String id) async {
    final debts = widget.dependencies.debtViewModel;
    final settings = widget.dependencies.settingsViewModel;
    if (debts.state.byId(id) == null) await debts.load();
    // The repayment form shows wallet balances.
    await settings.load();
    if (!mounted || debts.state.byId(id) == null) return;
    await showDebtDetail(
      context,
      debtId: id,
      viewModel: debts,
      settingsViewModel: settings,
      categoryTagRepository: widget.dependencies.categoryTagRepository,
    );
  }

  Future<void> _addDebt() async {
    final settings = widget.dependencies.settingsViewModel;
    // Balances must include whatever was recorded since the last visit.
    await settings.load();
    if (!mounted) return;
    final saved = await showDebtForm(
      context,
      viewModel: widget.dependencies.debtViewModel,
      settingsViewModel: settings,
      categoryTagRepository: widget.dependencies.categoryTagRepository,
    );
    if (saved == null || !mounted) return;
    _openDebts(direction: saved.direction);
    OcReaction.show(context, OcMotion.write, message: 'Ốc ghi vào sổ rồi');
  }

  void _openQrScanner() {
    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => VietQrScannerScreen(
              viewModel: widget.dependencies.autoSyncViewModel,
              categoryTagRepository: widget.dependencies.categoryTagRepository,
            ),
          ),
        )
        .then((_) {
          widget.dependencies.dashboardViewModel.load();
          widget.dependencies.transactionsViewModel.load();
        });
  }

  static const _navItems = [
    CashFlowNavItem(
      label: 'Tổng quan',
      iconAsset: 'assets/icons/bookOpen.png',
    ),
    CashFlowNavItem(
      label: 'Giao dịch',
      iconAsset: 'assets/icons/receipt.png',
    ),
    CashFlowNavItem(
      label: 'Thống kê',
      iconAsset: 'assets/icons/trendingUp.png',
    ),
    CashFlowNavItem(
      label: 'Cài đặt',
      iconAsset: 'assets/icons/wallet.png',
    ),
  ];

  void _onSelectTab(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
      _visitedTabs.add(index);
    });
    if (index == 0) {
      unawaited(widget.dependencies.dashboardViewModel.refreshBudget());
    }
  }

  void _openAutoSync() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AutoSyncScreen(viewModel: widget.dependencies.autoSyncViewModel),
      ),
    );
  }

  void _openMap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TransactionsMapScreen(
          viewModel: widget.dependencies.transactionsViewModel,
          categoryTagRepository: widget.dependencies.categoryTagRepository,
        ),
      ),
    );
  }

  void _openQuickAdd() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CashFlowSheetHeader(
                title: 'Thêm giao dịch',
                subtitle: 'Ghi tay, nói, quét VietQR, chuyển ví hoặc vay nợ',
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.xs,
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _QuickAddOptionTile(
                              pose: OcPose.firstEntry,
                              title: 'Thủ công',
                              subtitle: 'Nhập số tiền & ảnh',
                              onTap: () {
                                Navigator.of(sheetCtx).pop();
                                _openManualAddSheet();
                              },
                            ),
                          ),
                          const AppGap.sm(),
                          Expanded(
                            child: _QuickAddOptionTile(
                              pose: OcPose.qrWaiting,
                              title: 'Quét QR',
                              subtitle: 'Chọn ví & chuyển tiền',
                              onTap: () {
                                Navigator.of(sheetCtx).pop();
                                _openQrScanner();
                              },
                            ),
                          ),
                        ],
                      ),
                      const AppGap.sm(),
                      _WideOptionTile(
                        art: const _VoiceArt(),
                        title: 'Nhập bằng giọng nói',
                        subtitle: 'Nói “Ăn trưa 45 nghìn tiền mặt”',
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _openVoiceQuickAdd();
                        },
                      ),
                      const AppGap.sm(),
                      _WideOptionTile(
                        art: const OcMotionPlayer(OcMotion.swapShell, size: 92),
                        title: 'Chuyển khoản',
                        subtitle: 'Từ ví này sang ví khác',
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _openTransfer();
                        },
                      ),
                      const AppGap.sm(),
                      _WideOptionTile(
                        art: const OcMascot(OcPose.emptyAnalytics, size: 92),
                        title: 'Cho vay / đi vay',
                        subtitle: 'Ghi sổ nợ, Ốc nhắc khi tới hạn',
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _addDebt();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openTransfer() async {
    final settings = widget.dependencies.settingsViewModel;
    // Balances must include whatever was recorded since the last visit.
    await settings.load();
    if (!mounted) return;
    final saved = await showTransferSheet(
      context,
      viewModel: settings,
      categoryTagRepository: widget.dependencies.categoryTagRepository,
    );
    if (saved == null || !mounted) return;
    OcReaction.show(
      context,
      OcMotion.swapShell,
      message:
          'Đã chuyển ${CurrencyFormatter.formatVnd(saved.amount)} '
          'sang ${saved.toWallet}',
    );
  }

  Future<void> _openVoiceQuickAdd() async {
    if (_voiceQuickInProgress) return;
    _voiceQuickInProgress = true;
    try {
      final heard = await BankNotificationBridge().startVoiceInput();
      if (!mounted) return;
      if (heard.isErr) {
        OcReaction.show(
          context,
          OcMotion.crack,
          message: 'Máy này chưa có nhập giọng nói',
        );
        return;
      }
      final spoken = heard.when(ok: (text) => text, err: (_) => null);
      if (spoken == null) return;
      final wallets = widget.dependencies.categoryTagRepository.currentWallets
          .map((w) => w.name)
          .toList();
      final parsed = NaturalTransactionParser.parse(
        spoken,
        availableWallets: wallets,
        learnedCategoryService: widget.dependencies.learnedCategoryService,
      );
      unawaited(_openManualAddSheet(
        initialAmount: parsed.amount,
        initialTitle: parsed.title.isNotEmpty ? parsed.title : null,
        initialWallet: parsed.walletName,
        initialType: parsed.type,
        initialCategory: parsed.category,
      ));
      OcReaction.show(context, OcMotion.write, message: 'Ốc chép xong rồi');
    } finally {
      _voiceQuickInProgress = false;
    }
  }

  Future<void> _openManualAddSheet({
    int? initialAmount,
    String? initialTitle,
    String? initialWallet,
    CashEntryType? initialType,
    String? initialCategory,
  }) async {
    final saveLocation = await widget.dependencies.settingsViewModel
        .shouldSaveLocation();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      builder: (_) => AddTransactionSheet(
        initialAmount: initialAmount,
        initialTitle: initialTitle,
        initialWallet: initialWallet,
        initialType: initialType,
        initialCategory: initialCategory,
        saveLocation: saveLocation,
        categoryTagRepository: widget.dependencies.categoryTagRepository,
        templateService: widget.dependencies.templateService,
        learnedCategoryService: widget.dependencies.learnedCategoryService,
        onSave: (entry) async {
          await widget.dependencies.dashboardViewModel.addEntry(entry);
          if (_selectedIndex == 1) {
            await widget.dependencies.transactionsViewModel.load();
          } else if (_selectedIndex == 2) {
            await widget.dependencies.analyticsViewModel.load();
          } else if (_selectedIndex == 3) {
            await widget.dependencies.settingsViewModel.load();
          }
        },
      ),
    );
  }

  late final List<Widget> _pages = [
    DashboardScreen(
      viewModel: widget.dependencies.dashboardViewModel,
      categoryTagRepository: widget.dependencies.categoryTagRepository,
      onOpenTransactions: () => _onSelectTab(1),
      onOpenAutoSync: _openAutoSync,
      onOpenMap: _openMap,
      shouldSaveLocation:
          widget.dependencies.settingsViewModel.shouldSaveLocation,
      debtViewModel: widget.dependencies.debtViewModel,
      onOpenDebts: _openDebts,
    ),
    TransactionsScreen(
      viewModel: widget.dependencies.transactionsViewModel,
      categoryTagRepository: widget.dependencies.categoryTagRepository,
      templateService: widget.dependencies.templateService,
      onOpenDebt: _openDebt,
    ),
    AnalyticsScreen(
      viewModel: widget.dependencies.analyticsViewModel,
      categoryTagRepository: widget.dependencies.categoryTagRepository,
    ),
    SettingsWalletsScreen(
      viewModel: widget.dependencies.settingsViewModel,
      categoryTagRepository: widget.dependencies.categoryTagRepository,
      analyticsViewModel: widget.dependencies.analyticsViewModel,
      autoSyncViewModel: widget.dependencies.autoSyncViewModel,
      templateService: widget.dependencies.templateService,
      debtViewModel: widget.dependencies.debtViewModel,
      onOpenDebts: _openDebts,
      appUpdateService: widget.dependencies.appUpdateService,
      databaseBackupService: widget.dependencies.databaseBackupService,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (_showSplash) {
      body = CashFlowSplashScreen(
        key: const ValueKey('cashflow-splash'),
        duration: const Duration(milliseconds: 400),
        onFinished: () {
          if (mounted) {
            setState(() => _showSplash = false);
            _flushReaction();
            unawaited(_maybeCheckForAppUpdate());
          }
        },
      );
      return body;
    }

    if (_locked) {
      return _BiometricLockScreen(
        onUnlock: _authenticateBiometric,
      );
    }

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final stack = IndexedStack(
            index: _selectedIndex,
            sizing: StackFit.expand,
            children: [
              for (var i = 0; i < _pages.length; i++)
                _visitedTabs.contains(i) ? _pages[i] : const SizedBox.shrink(),
            ],
          );
          if (constraints.maxWidth > 760) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: stack,
              ),
            );
          }
          return stack;
        },
      ),
      bottomNavigationBar: CashFlowBottomNav(
        selectedIndex: _selectedIndex,
        onSelect: _onSelectTab,
        items: _navItems,
        onCenterAdd: _openQuickAdd,
      ),
    );
  }
}

class _QuickAddOptionTile extends StatelessWidget {
  const _QuickAddOptionTile({
    required this.pose,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final OcPose pose;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.ink, width: AppStroke.carved),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: OcMascot(pose, size: 104)),
            const SizedBox(height: AppSpacing.sm),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ốc with a microphone badge.
class _VoiceArt extends StatelessWidget {
  const _VoiceArt();

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomRight,
    children: [
      const OcMascot(OcPose.moodSafe, size: 92),
      Container(
        width: 32,
        height: 32,
        margin: const EdgeInsets.only(bottom: AppSpacing.xs),
        decoration: BoxDecoration(
          color: AppColors.gold,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.ink, width: AppStroke.carved),
        ),
        child: const Icon(LucideIcons.mic, size: 16, color: AppColors.ink),
      ),
    ],
  );
}

class _WideOptionTile extends StatelessWidget {
  const _WideOptionTile({
    required this.art,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Widget art;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Ink(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(AppRadius.xl),
          border: Border.all(color: AppColors.ink, width: AppStroke.carved),
        ),
        child: Row(
          children: [
            art,
            const AppGap.sm(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.arrowRight, size: 20, color: scheme.primary),
            const AppGap.xxs(),
          ],
        ),
      ),
    );
  }
}

class _BiometricLockScreen extends StatelessWidget {
  const _BiometricLockScreen({required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const OcMascot(OcPose.lock, size: 200),
                const AppGap.md(),
                Text(
                  'CashFlow đang khóa',
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const AppGap.xs(),
                Text(
                  'Xác thực vân tay, khuôn mặt hoặc mã PIN thiết bị để tiếp tục.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const AppGap.lg(),
                FilledButton.icon(
                  onPressed: onUnlock,
                  icon: const Icon(LucideIcons.fingerprintPattern),
                  label: const Text('Mở khóa ngay'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
