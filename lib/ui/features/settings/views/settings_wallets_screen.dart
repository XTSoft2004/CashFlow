import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/data/services/app_update_service.dart';
import 'package:cash_flow/data/services/database_backup_service.dart';
import 'package:cash_flow/data/services/template_service.dart';
import 'package:cash_flow/ui/features/settings/views/settings_debug_log_screen.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/app_progress_bar.dart';
import 'package:cash_flow/ui/components/atoms/app_switch.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/debt/view_models/debt_view_model.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/settings/views/budget_manager_screen.dart';
import 'package:cash_flow/ui/features/settings/views/category_tag_manager_screen.dart';
import 'package:cash_flow/ui/features/settings/views/widgets/wallet_balance_dialog.dart';
import 'package:cash_flow/ui/components/atoms/oc_mascot.dart';
import 'package:cash_flow/ui/components/atoms/oc_motion.dart';
import 'package:cash_flow/ui/components/molecules/confirm_dialog.dart';
import 'package:cash_flow/ui/features/settings/views/widgets/app_update_dialog.dart';

class SettingsWalletsScreen extends StatefulWidget {
  const SettingsWalletsScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
    this.analyticsViewModel,
    this.autoSyncViewModel,
    this.templateService,
    this.debtViewModel,
    this.onOpenDebts,
    this.appUpdateService,
    this.databaseBackupService,
  });

  final SettingsViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;
  final AnalyticsViewModel? analyticsViewModel;
  final AutoSyncViewModel? autoSyncViewModel;
  final TemplateService? templateService;
  final DebtViewModel? debtViewModel;
  final VoidCallback? onOpenDebts;
  final AppUpdateService? appUpdateService;
  final DatabaseBackupService? databaseBackupService;

  @override
  State<SettingsWalletsScreen> createState() => _SettingsWalletsScreenState();
}

class _SettingsWalletsScreenState extends State<SettingsWalletsScreen> {
  static final Listenable _noopListenable = ChangeNotifier();
  String _appVersionLabel = '1.0.0';
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await widget.viewModel.load();
      await widget.analyticsViewModel?.load();
      if (widget.appUpdateService != null) {
        final info = await widget.appUpdateService!.getCurrentAppInfo();
        if (mounted) {
          setState(() => _appVersionLabel = info.version.semanticLabel);
        }
      }
    });
  }

  Future<void> _checkForUpdatesManually() async {
    final updateService = widget.appUpdateService;
    if (updateService == null || _checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    try {
      final result = await updateService.checkForUpdate(ignoreSkipped: true);
      if (!mounted) return;
      switch (result) {
        case Ok(:final value):
          if (value.hasUpdate && value.latestRelease != null) {
            await AppUpdateDialog.show(
              context,
              currentInfo: value.currentInfo,
              release: value.latestRelease!,
              updateService: updateService,
              backupService: widget.databaseBackupService,
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Bạn đang dùng phiên bản mới nhất ($_appVersionLabel).',
                ),
              ),
            );
          }
        case Err(:final error):
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(error.toString())),
          );
      }
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
  }

  /// Loans have their own view model, which also resets their reminders.
  Future<void> _reloadAfterRestore() async {
    await widget.viewModel.load();
    await widget.debtViewModel?.load();
  }

  Future<void> _showBackupRestoreDialog() async {
    final backupService = widget.databaseBackupService;
    if (backupService == null) return;

    var backups = await backupService.listBackups();
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final jsonBackups = backups.where((b) => b.isJson).toList();
          return AlertDialog(
            title: const Text('Sao lưu & Khôi phục dữ liệu'),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ứng dụng tự động tạo bản sao lưu trước mỗi lần cập nhật (đồng thời lưu thêm tại Download/CashFlow_Backups). Bạn cũng có thể xuất hoặc khôi phục thủ công tại đây.',
                    style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const AppGap.sm(),
                  if (jsonBackups.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                      child: Text('Chưa có bản sao lưu nào.'),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 240),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: jsonBackups.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final item = jsonBackups[index];
                          final dt = item.createdAt.toLocal();
                          final dateLabel =
                              '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
                          final sizeKb = (item.sizeBytes / 1024).toStringAsFixed(1);
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: Text(
                              item.appVersion != null
                                  ? 'v${item.appVersion} · ${item.entryCount ?? 0} giao dịch'
                                  : item.fileName,
                            ),
                            subtitle: Text('$dateLabel · $sizeKb KB'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Lưu bản sao lưu ra máy',
                                  icon: const Icon(LucideIcons.download, size: 18),
                                  onPressed: () async {
                                    final exportRes = await backupService
                                        .exportBackupToDevice(item.filePath);
                                    if (!ctx.mounted) return;
                                    switch (exportRes) {
                                      case Ok(:final value):
                                        if (value && mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            const SnackBar(
                                              content: Text(
                                                'Đã lưu tệp sao lưu ra máy.',
                                              ),
                                            ),
                                          );
                                        }
                                      case Err(:final error):
                                        if (mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(error.toString()),
                                            ),
                                          );
                                        }
                                    }
                                  },
                                ),
                                TextButton(
                                  onPressed: () async {
                                    final res = await backupService
                                        .restoreFromJsonBackup(item.filePath);
                                    if (!ctx.mounted) return;
                                    switch (res) {
                                      case Ok(:final value):
                                        await _reloadAfterRestore();
                                        if (!ctx.mounted) return;
                                        Navigator.of(ctx).pop();
                                        if (mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Đã khôi phục $value giao dịch từ bản sao lưu.',
                                              ),
                                            ),
                                          );
                                        }
                                      case Err(:final error):
                                        if (mounted) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(error.toString()),
                                            ),
                                          );
                                        }
                                    }
                                  },
                                  child: const Text('Khôi phục'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Đóng'),
              ),
              OutlinedButton(
                onPressed: () async {
                  final res =
                      await backupService.importAndRestoreFromDevice();
                  if (!ctx.mounted) return;
                  switch (res) {
                    case Ok(:final value):
                      if (value == null) return;
                      await _reloadAfterRestore();
                      if (!ctx.mounted) return;
                      Navigator.of(ctx).pop();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Đã khôi phục $value giao dịch từ bản sao lưu.',
                            ),
                          ),
                        );
                      }
                    case Err(:final error):
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())),
                        );
                      }
                  }
                },
                child: const Text('Chọn từ máy'),
              ),
              FilledButton(
                onPressed: () async {
                  final res = await backupService.createPreUpdateBackup(
                    appVersion: _appVersionLabel,
                  );
                  if (!ctx.mounted) return;
                  switch (res) {
                    case Ok(:final value):
                      backups = await backupService.listBackups();
                      if (ctx.mounted) setDialogState(() {});
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Đã tạo bản sao lưu (${value.entryCount} giao dịch).',
                            ),
                          ),
                        );
                      }
                    case Err(:final error):
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())),
                        );
                      }
                  }
                },
                child: const Text('Sao lưu ngay'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmClearAllTransactions(int count) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Xóa toàn bộ giao dịch?',
      message:
          'Hành động này sẽ xóa vĩnh viễn $count giao dịch và đặt số dư các ví về 0 đ. Sổ vay nợ vẫn giữ nguyên. Không thể hoàn tác.',
      confirmLabel: 'Xóa tất cả',
      cancelLabel: 'Hủy',
      pose: OcPose.deleteAll,
    );
    if (!confirmed || !mounted) return;
    final deleted = await widget.viewModel.clearAllTransactions();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã xóa $deleted giao dịch.')),
    );
  }

  Future<void> _editBalance(String walletName, int balance) async {
    final next = await showWalletBalanceDialog(
      context,
      walletName: walletName,
      balance: balance,
    );
    if (next == null || next == balance) return;
    final result = await widget.viewModel.setWalletBalance(walletName, next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.when(
            ok: (_) =>
                'Số dư $walletName: ${CurrencyFormatter.formatVnd(next)}',
            err: (_) => 'Chưa lưu được số dư. Bạn thử lại nhé.',
          ),
        ),
      ),
    );
  }

  static const _fileChannel = MethodChannel('com.xtsoft.cashflow/notifications');

  Future<void> _exportCsvToFile(String csv) async {
    final now = DateTime.now();
    final dateTag =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final fileName = 'CashFlow-backup-$dateTag.csv';

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final saved = await _fileChannel.invokeMethod<bool>('saveCsvFile', {
          'fileName': fileName,
          'content': csv,
        });
        if (!mounted) return;
        if (saved == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Đã lưu tệp $fileName thành công.')),
          );
        }
        return;
      } on MissingPluginException {
        // Fall back to dialog preview when running in tests/non-Android hosts.
      }
    }
    if (!mounted) return;
    _showCsvExport(csv);
  }

  void _showCsvExport(String csv) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AppDialog(
        title: 'Xuất dữ liệu CSV',
        icon: LucideIcons.fileSpreadsheet,
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: SingleChildScrollView(
            child: SelectableText(
              csv,
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ),
        ),
        actions: [
          AppDialogAction(
            label: 'Đóng',
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          AppDialogAction(
            label: 'Sao chép CSV',
            isPrimary: true,
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await Clipboard.setData(ClipboardData(text: csv));
              if (!ctx.mounted) return;
              Navigator.of(ctx).pop();
              messenger.showSnackBar(
                const SnackBar(
                  content: Text('Đã sao chép dữ liệu CSV đầy đủ vào bộ nhớ tạm.'),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showCsvImportDialog() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _CsvImportDialog(
        onPickFile: () async {
          try {
            return await _fileChannel.invokeMethod<String>('pickCsvFile');
          } on MissingPluginException {
            return null;
          }
        },
        onImport: (csvText, onProgress) async {
          final photoDir = kIsWeb
              ? null
              : p.join(await getDatabasesPath(), 'cashflow_imported_photos');
          return widget.viewModel.importCsv(
            csvText,
            photoOutputDir: photoDir,
            onProgress: onProgress,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: const CashFlowHeader(
        title: 'Ví & Cài đặt',
        subtitle: 'Ví tiền, danh mục & bảo mật',
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;
          final wallets = state.walletBalances;

          final walletsSection = AnimatedBuilder(
            animation: widget.categoryTagRepository ?? _noopListenable,
            builder: (context, _) {
              final managedWallets =
                  widget.categoryTagRepository?.currentWallets;
              final displayWallets = managedWallets != null
                  ? managedWallets
                        .map(
                          (w) => (
                            name: w.name,
                            balance: wallets[w.name] ?? 0,
                            iconKey: w.iconKey,
                            color: Color(w.colorValue),
                          ),
                        )
                        .toList()
                  : wallets.entries
                        .map(
                          (e) => (
                            name: e.key,
                            balance: e.value,
                            iconKey: 'wallet',
                            color: AppColors.walletColor(e.key),
                          ),
                        )
                        .toList();

              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.xs,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: 'Ví của tôi',
                      trailing: widget.categoryTagRepository != null
                          ? TextButton.icon(
                              onPressed: () =>
                                  CategoryTagManagerScreen.openWalletEditor(
                                    context,
                                    repository: widget.categoryTagRepository!,
                                    autoSyncViewModel: widget.autoSyncViewModel,
                                  ),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(LucideIcons.plus, size: 15),
                              label: const Text('Thêm ví'),
                            )
                          : Text(
                              '${displayWallets.length} tài khoản',
                              style: textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                    ),
                    const AppGap.xs(),
                    SizedBox(
                      height: MediaQuery.textScalerOf(context).scale(1) > 1.3
                          ? 116
                          : 92,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: displayWallets.length,
                        separatorBuilder: (_, _) => const AppGap.xs(),
                        itemBuilder: (context, idx) {
                          final w = displayWallets[idx];
                          final isPositive = w.balance >= 0;
                          return SizedBox(
                            width: 174,
                            child: AppCard(
                              onTap: () => _editBalance(w.name, w.balance),
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      WalletAvatar(
                                        walletName: w.name,
                                        iconKey: w.iconKey,
                                        color: w.color,
                                        size: 26,
                                      ),
                                      const AppGap.xs(),
                                      Expanded(
                                        child: Text(
                                          w.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.labelMedium
                                              ?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ),
                                      const AppGap.xxs(),
                                      Icon(
                                        LucideIcons.pencil,
                                        size: 16,
                                        color: scheme.primary,
                                        semanticLabel: 'Chỉnh số dư',
                                      ),
                                    ],
                                  ),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      CurrencyFormatter.formatVnd(w.balance),
                                      maxLines: 1,
                                      style: textTheme.titleSmall?.copyWith(
                                        color: isPositive
                                            ? AppColors.incomeFor(context)
                                            : AppColors.expenseFor(context),
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );

          final settingsItems = [
            if (widget.categoryTagRepository != null) ...[
              const SectionHeader(title: 'Phân loại & Hạn mức'),
              const AppGap.xs(),
              AnimatedBuilder(
                animation: widget.categoryTagRepository ?? _noopListenable,
                builder: (context, _) {
                  final walletCount =
                      widget.categoryTagRepository!.currentWallets.length;
                  final catCount =
                      widget.categoryTagRepository!.currentCategories.length;
                  return AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Column(
                      children: [
                        _SettingsNavTile(
                          icon: LucideIcons.landmark,
                          title: 'Quản lý Ví / Ngân hàng',
                          subtitle: '$walletCount ví · Thêm ngân hàng & ví mới',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CategoryTagManagerScreen(
                                mode: CategoryTagManagerMode.wallet,
                                repository: widget.categoryTagRepository!,
                                autoSyncViewModel: widget.autoSyncViewModel,
                              ),
                            ),
                          ),
                        ),
                        const Divider(),
                        _SettingsNavTile(
                          icon: LucideIcons.tags,
                          title: 'Quản lý danh mục',
                          subtitle:
                              '$catCount danh mục · Tên, màu & biểu tượng',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CategoryTagManagerScreen(
                                mode: CategoryTagManagerMode.category,
                                repository: widget.categoryTagRepository!,
                                analyticsViewModel: widget.analyticsViewModel,
                              ),
                            ),
                          ),
                        ),
                        if (widget.analyticsViewModel != null) ...[
                          const Divider(),
                          ListenableBuilder(
                            listenable: widget.analyticsViewModel!,
                            builder: (context, _) {
                              final budgetCount = widget
                                  .analyticsViewModel!
                                  .state
                                  .budgets
                                  .length;
                              return _SettingsNavTile(
                                icon: LucideIcons.gauge,
                                title: 'Quản lý hạn mức',
                                subtitle:
                                    '$budgetCount hạn mức · Thiết lập ngưỡng chi',
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => BudgetManagerScreen(
                                      analyticsViewModel:
                                          widget.analyticsViewModel!,
                                      categoryTagRepository:
                                          widget.categoryTagRepository,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                        if (widget.debtViewModel case final debts?) ...[
                          const Divider(),
                          ListenableBuilder(
                            listenable: debts,
                            builder: (context, _) => _SettingsNavTile(
                              icon: LucideIcons.handCoins,
                              title: 'Sổ vay nợ',
                              subtitle: debts.state.open.isEmpty
                                  ? 'Cho vay, đi vay, trả dần & nhắc hạn'
                                  : '${debts.state.open.length} khoản chưa xong',
                              onTap: () => widget.onOpenDebts?.call(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
              const AppGap.md(),
            ],
            const SectionHeader(title: 'Bảo mật & Quyền riêng tư'),
            const AppGap.xs(),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xxs,
              ),
              child: Column(
                children: [
                  _SettingsSwitchTile(
                    icon: LucideIcons.fingerprintPattern,
                    title: 'Khóa bằng vân tay / FaceID',
                    value: state.biometricLockEnabled,
                    onChanged: (value) async {
                      if (!value) {
                        widget.viewModel.toggleBiometric(false);
                        return;
                      }
                      final auth = LocalAuthentication();
                      var ok = false;
                      try {
                        final supported = await auth.isDeviceSupported();
                        if (supported) {
                          ok = await auth.authenticate(
                            localizedReason:
                                'Xác thực để bật khóa bảo mật CashFlow',
                            biometricOnly: false,
                          );
                        }
                      } catch (_) {
                        ok = false;
                      }
                      if (!context.mounted) return;
                      if (ok) {
                        widget.viewModel.toggleBiometric(true);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Thiết bị chưa hỗ trợ hoặc xác thực không thành công.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                  const Divider(),
                  _SettingsSwitchTile(
                    icon: LucideIcons.eyeOff,
                    title: 'Ẩn số dư khi mở ứng dụng',
                    value: state.hideAmountOnLaunch,
                    onChanged: widget.viewModel.toggleHideOnLaunch,
                  ),
                  const Divider(),
                  _SettingsSwitchTile(
                    icon: LucideIcons.bellOff,
                    title: 'Ẩn số tiền trên thông báo',
                    value: state.hideAmountInNotifications,
                    onChanged: widget.viewModel.toggleHideInNotifications,
                  ),
                  const Divider(),
                  _SettingsSwitchTile(
                    icon: LucideIcons.mapPin,
                    title: 'Lưu vị trí mỗi giao dịch',
                    subtitle: state.saveLocation
                        ? 'Giao dịch mới được ghim lên bản đồ'
                        : 'Giao dịch mới không kèm vị trí',
                    value: state.saveLocation,
                    onChanged: widget.viewModel.toggleSaveLocation,
                  ),
                ],
              ),
            ),
            const AppGap.md(),
            const SectionHeader(title: 'Dữ liệu & Mở rộng'),
            const AppGap.xs(),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xxs,
              ),
              child: Column(
                children: [
                  _SettingsNavTile(
                    icon: LucideIcons.upload,
                    title: 'Nhập dữ liệu CSV',
                    subtitle: 'Khôi phục mọi thứ có trong tệp đã xuất',
                    onTap: _showCsvImportDialog,
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.download,
                    title: 'Xuất dữ liệu CSV',
                    subtitle:
                        '${state.entries.length} giao dịch, kèm chuyển khoản, vay nợ, số dư & ảnh',
                    onTap: () => _exportCsvToFile(state.exportCsv()),
                  ),
                  if (widget.databaseBackupService != null) ...[
                    const Divider(),
                    _SettingsNavTile(
                      icon: LucideIcons.shieldCheck,
                      title: 'Sao lưu & Khôi phục',
                      subtitle:
                          'Tự động sao lưu dữ liệu trước khi cập nhật',
                      onTap: _showBackupRestoreDialog,
                    ),
                  ],
                  if (widget.appUpdateService != null) ...[
                    const Divider(),
                    _SettingsNavTile(
                      icon: LucideIcons.refreshCw,
                      title: 'Kiểm tra cập nhật',
                      subtitle: _checkingUpdate
                          ? 'Đang kiểm tra phiên bản mới từ GitHub...'
                          : 'Phiên bản hiện tại: $_appVersionLabel',
                      onTap: _checkingUpdate ? null : _checkForUpdatesManually,
                    ),
                  ],
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.terminal,
                    title: 'Debug Log',
                    subtitle: 'Xem nhật ký lỗi & sự kiện hệ thống',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SettingsDebugLogScreen(),
                      ),
                    ),
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.trash2,
                    title: 'Xóa toàn bộ giao dịch',
                    subtitle: state.entries.isEmpty
                        ? 'Hiện chưa có giao dịch nào'
                        : 'Xóa vĩnh viễn ${state.entries.length} giao dịch đã lưu',
                    tintColor: AppColors.expenseFor(context),
                    onTap: state.entries.isEmpty
                        ? null
                        : () => _confirmClearAllTransactions(
                              state.entries.length,
                            ),
                  ),
                ],
              ),
            ),
            const AppGap.md(),
            AppCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  const OcMascot(OcPose.firstEntry, size: 84),
                  const AppGap.sm(),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CashFlow',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Quản lý thu chi cá nhân · Phiên bản $_appVersionLabel',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ];

          return LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(1);
              final useUnifiedScroll =
                  constraints.maxHeight < 520 || textScale > 1.4;

              if (useUnifiedScroll) {
                return ListView(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  children: [
                    walletsSection,
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: settingsItems,
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  walletsSection,
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.md,
                        AppSpacing.lg,
                      ),
                      children: settingsItems,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon, this.color});

  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: tint?.withValues(alpha: 0.12) ?? AppColors.goldSoft,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Icon(icon, size: 18, color: tint ?? AppColors.ink),
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  const _SettingsNavTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.tintColor,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color? tintColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final effectiveColor = tintColor ?? scheme.onSurface;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            _SettingsIcon(icon: icon, color: tintColor),
            const AppGap.sm(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(color: effectiveColor),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const AppGap.xs(),
            Icon(
              LucideIcons.chevronRight,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSwitchTile extends StatelessWidget {
  const _SettingsSwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          _SettingsIcon(icon: icon),
          const AppGap.sm(),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          const AppGap.xs(),
          AppSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _CsvImportDialog extends StatefulWidget {
  const _CsvImportDialog({
    required this.onPickFile,
    required this.onImport,
  });

  final Future<String?> Function() onPickFile;
  final Future<({int imported, int skipped})> Function(
    String csvText,
    void Function(int current, int total) onProgress,
  ) onImport;

  @override
  State<_CsvImportDialog> createState() => _CsvImportDialogState();
}

class _CsvImportDialogState extends State<_CsvImportDialog> {
  bool _isWorking = false;
  bool _isReadingFile = false;
  int _current = 0;
  int _total = 0;
  String? _statusText;
  String? _errorText;

  Future<void> _pickAndImport() async {
    setState(() {
      _isWorking = true;
      _isReadingFile = true;
      _current = 0;
      _total = 0;
      _statusText = 'Đang chọn và đọc tệp sao lưu...';
      _errorText = null;
    });

    final csvText = await widget.onPickFile();
    if (!mounted) return;
    if (csvText == null || csvText.trim().isEmpty) {
      setState(() {
        _isWorking = false;
        _isReadingFile = false;
        _statusText = null;
      });
      return;
    }

    setState(() {
      _isReadingFile = false;
      _statusText = 'Đang giải mã ảnh & khôi phục dữ liệu...';
    });

    final result = await widget.onImport(csvText, (current, total) {
      if (!mounted) return;
      setState(() {
        _current = current;
        _total = total;
        _statusText = 'Đang khôi phục ($current / $total)...';
      });
    });

    if (!mounted) return;
    if (result.imported == 0 && result.skipped == 0) {
      setState(() {
        _isWorking = false;
        _statusText = null;
        _errorText = 'Không đọc được dữ liệu hợp lệ nào từ tệp đã chọn.';
      });
      return;
    }

    setState(() {
      _isWorking = false;
      _current = _total;
      _statusText =
          'Hoàn tất! Đã nhập ${result.imported} mục'
          '${result.skipped > 0 ? ', bỏ qua ${result.skipped} mục' : ''}.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final ratio = _total > 0 ? (_current / _total).clamp(0.0, 1.0) : 0.0;
    final pct = (ratio * 100).round();

    return AppDialog(
      title: 'Khôi phục dữ liệu CSV',
      icon: LucideIcons.upload,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: _isWorking
                ? const OcMotionPlayer(
                    OcMotion.import,
                    size: 132,
                    loop: true,
                  )
                : OcMascot(
                    _statusText == null
                        ? OcPose.restoreCsv
                        : OcPose.saveSuccess,
                    size: 132,
                  ),
          ),
          const AppGap.xs(),
          if (!_isWorking && _statusText == null)
            Text(
              'Chọn tệp sao lưu .csv đã xuất trước đó để khôi phục giao dịch, chuyển khoản, sổ vay nợ, số dư đã chỉnh, vị trí và ảnh.',
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          if (_isWorking || _statusText != null) ...[
            Text(
              _statusText ?? '',
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
            const AppGap.sm(),
            if (_isReadingFile || _total == 0 && _isWorking)
              const ClipRRect(
                borderRadius: AppRadius.chip,
                child: LinearProgressIndicator(minHeight: 6),
              )
            else ...[
              AppProgressBar(
                value: ratio,
                height: 8,
                color: AppColors.incomeFor(context),
              ),
              const AppGap.xs(),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$pct%',
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.incomeFor(context),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ],
          if (_errorText != null) ...[
            const AppGap.xs(),
            Text(
              _errorText!,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.expenseFor(context),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (!_isWorking)
          AppDialogAction(
            label: _statusText != null ? 'Đóng' : 'Hủy',
            onPressed: () => Navigator.of(context).pop(),
          ),
        if (!_isWorking && _statusText == null)
          AppDialogAction(
            label: 'Chọn tệp sao lưu',
            isPrimary: true,
            onPressed: _pickAndImport,
          ),
      ],
    );
  }
}
