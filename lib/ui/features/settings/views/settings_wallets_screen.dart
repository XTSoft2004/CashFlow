import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/utils/bank_notification_parser.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';
import 'package:cash_flow/ui/components/atoms/app_badge.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/wallet_avatar.dart';
import 'package:cash_flow/ui/components/molecules/app_card.dart';
import 'package:cash_flow/ui/components/organisms/cashflow_header.dart';
import 'package:cash_flow/ui/components/organisms/section_header.dart';
import 'package:cash_flow/ui/features/analytics/view_models/analytics_view_model.dart';
import 'package:cash_flow/ui/features/settings/view_models/settings_view_model.dart';
import 'package:cash_flow/ui/features/settings/views/budget_manager_screen.dart';
import 'package:cash_flow/ui/features/settings/views/category_tag_manager_screen.dart';

class SettingsWalletsScreen extends StatefulWidget {
  const SettingsWalletsScreen({
    super.key,
    required this.viewModel,
    this.categoryTagRepository,
    this.analyticsViewModel,
  });

  final SettingsViewModel viewModel;
  final CategoryTagRepository? categoryTagRepository;
  final AnalyticsViewModel? analyticsViewModel;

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

  void _showCsvExport(String csv) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xuất dữ liệu CSV'),
        content: SingleChildScrollView(
          child: SelectableText(
            csv,
            style: Theme.of(ctx).textTheme.bodySmall,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Đóng'),
          ),
        ],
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
        subtitle: 'Quản lý ví, phân loại & bảo mật',
      ),
      body: ListenableBuilder(
        listenable: widget.viewModel,
        builder: (context, _) {
          final state = widget.viewModel.state;
          final wallets = state.walletBalances;

          final walletsSection = AnimatedBuilder(
            animation: widget.categoryTagRepository ?? _noopListenable,
            builder: (context, _) {
              final managedWallets = widget.categoryTagRepository?.currentWallets;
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
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CategoryTagManagerScreen(
                                    mode: CategoryTagManagerMode.wallet,
                                    repository: widget.categoryTagRepository!,
                                  ),
                                ),
                              ),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.add_rounded, size: 16),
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
                            width: 152,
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
                                        size: 28,
                                      ),
                                      const AppGap.xs(),
                                      Expanded(
                                        child: Text(
                                          w.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: textTheme.labelMedium?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (BankNotificationParser.supportsAutoSync(
                                        w.name,
                                      ))
                                        Tooltip(
                                          message: 'Hỗ trợ Auto-Sync thông báo',
                                          child: Container(
                                            padding: const EdgeInsets.all(3),
                                            decoration: BoxDecoration(
                                              color: AppColors.incomeFor(
                                                context,
                                              ).withValues(alpha: 0.14),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              Icons.bolt_rounded,
                                              size: 12,
                                              color: AppColors.incomeFor(
                                                context,
                                              ),
                                            ),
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
                                        fontWeight: FontWeight.w800,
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
                      horizontal: AppSpacing.sm + 2,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Column(
                      children: [
                        _SettingsNavTile(
                          icon: Icons.account_balance_rounded,
                          iconColor: AppColors.seed,
                          title: 'Quản lý Ví / Ngân hàng',
                          subtitle: '$walletCount ví • Thêm ngân hàng & ví mới',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CategoryTagManagerScreen(
                                mode: CategoryTagManagerMode.wallet,
                                repository: widget.categoryTagRepository!,
                              ),
                            ),
                          ),
                        ),
                        const Divider(),
                        _SettingsNavTile(
                          icon: Icons.category_rounded,
                          iconColor: const Color(0xFFD97706),
                          title: 'Quản lý danh mục',
                          subtitle: '$catCount danh mục • Thêm, sửa, xóa & icon',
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
                                icon: Icons.speed_rounded,
                                iconColor: const Color(0xFF0284C7),
                                title: 'Quản lý hạn mức',
                                subtitle:
                                    '$budgetCount hạn mức • Thêm, sửa, xóa ngưỡng chi',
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
            const SectionHeader(title: 'Giao diện'),
            const AppGap.xs(),
            _ThemeModeSelector(
              selected: state.themeMode,
              onChanged: widget.viewModel.setThemeMode,
            ),
            const AppGap.md(),
            const SectionHeader(title: 'Bảo mật & Quyền riêng tư'),
            const AppGap.xs(),
            AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm + 2,
                vertical: AppSpacing.xxs,
              ),
              child: Column(
                children: [
                  _SettingsSwitchTile(
                    icon: Icons.fingerprint_rounded,
                    iconColor: AppColors.seed,
                    title: 'Khóa Vân tay / FaceID',
                    value: state.biometricLockEnabled,
                    onChanged: widget.viewModel.toggleBiometric,
                  ),
                  const Divider(),
                  _SettingsSwitchTile(
                    icon: Icons.visibility_off_rounded,
                    iconColor: const Color(0xFF0284C7),
                    title: 'Ẩn số tiền khi mở app',
                    value: state.hideAmountOnLaunch,
                    onChanged: widget.viewModel.toggleHideOnLaunch,
                  ),
                  const Divider(),
                  _SettingsSwitchTile(
                    icon: Icons.notifications_paused_rounded,
                    iconColor: const Color(0xFF7C3AED),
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
                horizontal: AppSpacing.sm + 2,
                vertical: AppSpacing.xxs,
              ),
              child: Column(
                children: [
                  _SettingsNavTile(
                    icon: Icons.file_download_outlined,
                    iconColor: AppColors.seed,
                    title: 'Xuất dữ liệu CSV',
                    subtitle: '${state.entries.length} giao dịch đã lưu',
                    onTap: () => _showCsvExport(state.exportCsv()),
                  ),
                  const Divider(),
                  const _SettingsNavTile(
                    icon: Icons.mail_outline_rounded,
                    iconColor: Color(0xFFDB2777),
                    title: 'Đồng bộ Gmail',
                    subtitle: 'Tự động đọc biến động số dư qua email',
                    trailing: AppBadge(label: 'Sắp ra mắt'),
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
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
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
                        AppSpacing.md,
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

class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector({
    required this.selected,
    required this.onChanged,
  });

  final ThemeMode selected;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    final trackBg =
        isLight ? AppColors.lightSoftSurface : AppColors.darkSoftSurface;
    final activeBg = isLight ? AppColors.lightCard : AppColors.darkCard;
    final borderColor =
        isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder;

    const options = [
      (
        mode: ThemeMode.system,
        label: 'Hệ thống',
        icon: Icons.brightness_auto_rounded,
      ),
      (
        mode: ThemeMode.light,
        label: 'Sáng',
        icon: Icons.light_mode_rounded,
      ),
      (
        mode: ThemeMode.dark,
        label: 'Tối',
        icon: Icons.dark_mode_rounded,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxs),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = opt.mode == selected;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(opt.mode),
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.xs + 2,
                  horizontal: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? activeBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: isSelected
                        ? scheme.primary.withValues(alpha: 0.35)
                        : Colors.transparent,
                  ),
                  boxShadow: isSelected ? AppShadows.subtle(isLight) : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      opt.icon,
                      size: 16,
                      color: isSelected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: isSelected
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  const _SettingsNavTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const AppGap.sm(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall,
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
            if (trailing != null)
              Flexible(child: trailing!)
            else
              Icon(
                Icons.chevron_right_rounded,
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
    required this.iconColor,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs + 2),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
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
          Switch.adaptive(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}
