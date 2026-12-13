import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/data/services/template_service.dart';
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
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/settings/views/budget_manager_screen.dart';
import 'package:cash_flow/ui/features/settings/views/category_tag_manager_screen.dart';

class SettingsWalletsScreen extends StatefulWidget {
  const SettingsWalletsScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
    this.analyticsViewModel,
    this.autoSyncViewModel,
    this.templateService,
  });

  final SettingsViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;
  final AnalyticsViewModel? analyticsViewModel;
  final AutoSyncViewModel? autoSyncViewModel;
  final TemplateService? templateService;

  @override
  State<SettingsWalletsScreen> createState() => _SettingsWalletsScreenState();
}

class _SettingsWalletsScreenState extends State<SettingsWalletsScreen> {
  static final Listenable _noopListenable = ChangeNotifier();

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await widget.viewModel.load();
      await widget.analyticsViewModel?.load();
    });
  }

  Future<void> _confirmClearAllTransactions(int count) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Xoá toàn bộ giao dịch?'),
        content: Text(
          'Hành động này sẽ xoá vĩnh viễn $count giao dịch và đặt số dư các ví về 0 đ. Không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.expenseFor(dialogCtx),
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Xoá tất cả'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final deleted = await widget.viewModel.clearAllTransactions();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã xoá $deleted giao dịch.')),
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
            SnackBar(content: Text('Đã lưu file $fileName thành công.')),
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
                                      if (BankNotificationParser.supportsAutoSync(
                                        w.name,
                                      ))
                                        Tooltip(
                                          message: 'Hỗ trợ tự động ghi chép',
                                          child: Icon(
                                            LucideIcons.zap,
                                            size: 13,
                                            color: AppColors.incomeFor(context),
                                          ),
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
                    subtitle: 'Khôi phục giao dịch & ảnh từ CSV đã xuất',
                    onTap: _showCsvImportDialog,
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.download,
                    title: 'Xuất dữ liệu CSV',
                    subtitle:
                        '${state.entries.length} giao dịch · Lưu file .csv kèm ảnh Base64',
                    onTap: () => _exportCsvToFile(state.exportCsv()),
                  ),
                  const Divider(),
                  _SettingsNavTile(
                    icon: LucideIcons.trash2,
                    title: 'Xoá toàn bộ giao dịch',
                    subtitle: state.entries.isEmpty
                        ? 'Hiện chưa có giao dịch nào'
                        : 'Xoá vĩnh viễn ${state.entries.length} giao dịch đã lưu',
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
                  Container(
                    width: 44,
                    height: 44,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: Theme.of(context).dividerColor
                            .withValues(alpha: 0.4),
                      ),
                    ),
                    child: Image.asset(
                      'assets/branding/cashflow_logo.png',
                      fit: BoxFit.contain,
                    ),
                  ),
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
                          'Quản lý thu chi cá nhân · Phiên bản 1.0.0',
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
            Icon(icon, size: 18, color: tintColor ?? scheme.onSurfaceVariant),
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
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: 18, color: scheme.onSurfaceVariant),
          const AppGap.sm(),
          Expanded(
            child: Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall,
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
      _statusText = 'Đang chọn và đọc file backup...';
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
        _statusText = 'Đang khôi phục giao dịch ($current / $total)...';
      });
    });

    if (!mounted) return;
    if (result.imported == 0 && result.skipped == 0) {
      setState(() {
        _isWorking = false;
        _statusText = null;
        _errorText = 'Không đọc được giao dịch hợp lệ nào từ file đã chọn.';
      });
      return;
    }

    setState(() {
      _isWorking = false;
      _current = _total;
      _statusText =
          'Hoàn tất! Đã nhập ${result.imported} giao dịch'
          '${result.skipped > 0 ? ' (bỏ qua ${result.skipped} trùng lặp)' : ''}.';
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
          if (!_isWorking && _statusText == null)
            Text(
              'Chọn file backup .csv đã xuất trước đó để khôi phục toàn bộ giao dịch, vị trí và ảnh đính kèm.',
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
            label: 'Chọn file backup',
            isPrimary: true,
            onPressed: _pickAndImport,
          ),
      ],
    );
  }
}
