import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/app/di/app_dependencies.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/natural_transaction_parser.dart';
import 'package:cash_flow/data/services/app_update_service.dart';
import 'package:cash_flow/data/services/bank_notification_bridge.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_sheet_header.dart';
import 'package:cash_flow/ui/features/analytics/views/analytics_screen.dart';
import 'package:cash_flow/ui/features/auto_sync/views/auto_sync_screen.dart';
import 'package:cash_flow/ui/features/auto_sync/views/vietqr_scanner_screen.dart';
import 'package:cash_flow/ui/features/dashboard/views/dashboard_screen.dart';
import 'package:cash_flow/ui/features/onboarding/views/splash_screen.dart';
import 'package:cash_flow/ui/features/settings/views/settings_wallets_screen.dart';
import 'package:cash_flow/ui/features/settings/views/widgets/app_update_dialog.dart';
import 'package:cash_flow/ui/features/shell/views/widgets/cashflow_bottom_nav.dart';
import 'package:cash_flow/ui/features/transactions/views/transactions_map_screen.dart';
import 'package:cash_flow/ui/features/transactions/views/transactions_screen.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/add_transaction_sheet.dart';
import 'package:cash_flow/ui/features/transactions/views/widgets/transaction_detail_sheet.dart';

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
  bool _checkedAppUpdate = false;
  DateTime? _backgroundedAt;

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

  Future<void> _loadStartupPrivacy() async {
    await Future.wait([
      widget.dependencies.settingsViewModel.load(),
      widget.dependencies.learnedCategoryService.load(),
      widget.dependencies.templateService.applyDueRecurring(
        widget.dependencies.cashEntryRepository,
      ),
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
        return;
      }
      final ok = await auth.authenticate(
        localizedReason: 'Xác thực để mở khóa CashFlow',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (ok && mounted) {
        setState(() => _locked = false);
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
      widget.dependencies.autoSyncViewModel.startListeningNotifications();
      unawaited(
        widget.dependencies.templateService.applyDueRecurring(
          widget.dependencies.cashEntryRepository,
        ),
      );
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
    }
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
      icon: LucideIcons.bookOpen,
      selectedIcon: LucideIcons.bookOpen,
    ),
    CashFlowNavItem(
      label: 'Giao dịch',
      icon: LucideIcons.scrollText,
      selectedIcon: LucideIcons.scrollText,
    ),
    CashFlowNavItem(
      label: 'Thống kê',
      icon: LucideIcons.pieChart,
      selectedIcon: LucideIcons.pieChart,
    ),
    CashFlowNavItem(
      label: 'Cài đặt',
      icon: LucideIcons.wallet,
      selectedIcon: LucideIcons.wallet,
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
                subtitle: 'Chọn cách nhập thủ công hoặc quét mã VietQR',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _QuickAddOptionTile(
                        icon: LucideIcons.penLine,
                        title: 'Thủ công',
                        subtitle: 'Nhập số tiền & ảnh',
                        color: Theme.of(sheetCtx).colorScheme.primary,
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _openManualAddSheet();
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _QuickAddOptionTile(
                        icon: LucideIcons.qrCode,
                        title: 'Quét QR',
                        subtitle: 'Chọn ví & chuyển tiền',
                        color: AppColors.incomeFor(sheetCtx),
                        onTap: () {
                          Navigator.of(sheetCtx).pop();
                          _openQrScanner();
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openVoiceQuickAdd() async {
    if (_voiceQuickInProgress) return;
    _voiceQuickInProgress = true;
    try {
      final spoken = await BankNotificationBridge().startVoiceInput();
      if (!mounted || spoken == null || spoken.trim().isEmpty) return;
      final wallets = widget.dependencies.categoryTagRepository.currentWallets
          .map((w) => w.name)
          .toList();
      final parsed = NaturalTransactionParser.parse(
        spoken,
        availableWallets: wallets,
        learnedCategoryService: widget.dependencies.learnedCategoryService,
      );
      _openManualAddSheet(
        initialAmount: parsed.amount,
        initialTitle: parsed.title.isNotEmpty ? parsed.title : null,
        initialWallet: parsed.walletName,
        initialType: parsed.type,
        initialCategory: parsed.category,
      );
    } finally {
      _voiceQuickInProgress = false;
    }
  }

  void _openManualAddSheet({
    int? initialAmount,
    String? initialTitle,
    String? initialWallet,
    CashEntryType? initialType,
    String? initialCategory,
  }) {
    showModalBottomSheet<void>(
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
    ),
    TransactionsScreen(
      viewModel: widget.dependencies.transactionsViewModel,
      categoryTagRepository: widget.dependencies.categoryTagRepository,
      templateService: widget.dependencies.templateService,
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
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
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
          border: Border.all(color: AppColors.borderFor(context)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  child: Image.asset(
                    'assets/branding/cashflow_logo.png',
                    width: 72,
                    height: 72,
                  ),
                ),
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
