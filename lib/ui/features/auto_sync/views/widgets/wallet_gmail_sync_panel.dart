import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/data/services/imap_email_sync_service.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_button_bar.dart';
import 'package:cash_flow/ui/features/auto_sync/view_models/auto_sync_view_model.dart';
import 'package:cash_flow/ui/features/auto_sync/views/widgets/wallet_sync_date_range_picker.dart';

enum GmailConnectMethod { imap, oauth, notification }

/// Reusable per-wallet Gmail connection panel (IMAP, Google OAuth, or
/// Gmail app push notifications) used in both Wallet Editor & Auto-Sync.
class WalletGmailSyncPanel extends StatefulWidget {
  const WalletGmailSyncPanel({
    super.key,
    required this.walletName,
    required this.viewModel,
  });

  final String walletName;
  final AutoSyncViewModel viewModel;

  @override
  State<WalletGmailSyncPanel> createState() => _WalletGmailSyncPanelState();
}

class _WalletGmailSyncPanelState extends State<WalletGmailSyncPanel> {
  final _emailCtrl = TextEditingController();
  final _appPassCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _showGuide = false;
  GmailConnectMethod _method = GmailConnectMethod.oauth;

  @override
  void initState() {
    super.initState();
    _syncFields();
  }

  @override
  void didUpdateWidget(covariant WalletGmailSyncPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.walletName != widget.walletName) {
      _syncFields();
    }
  }

  void _syncFields() {
    final imapCfg = widget.viewModel.state
        .configForWallet(widget.walletName, method: 'imap');
    final oauthCfg = widget.viewModel.state
        .configForWallet(widget.walletName, method: 'oauth');
    _emailCtrl.text = imapCfg?.email ?? oauthCfg?.email ?? '';
    _appPassCtrl.clear();
    if (imapCfg != null && oauthCfg == null) {
      _method = GmailConnectMethod.imap;
    } else {
      _method = GmailConnectMethod.oauth;
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _appPassCtrl.dispose();
    super.dispose();
  }

  String _formatSyncTime(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month} · $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final walletName = widget.walletName.trim();

    if (walletName.isEmpty) {
      return Text(
        'Nhập tên ví trước để gắn tài khoản Gmail riêng.',
        style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      );
    }

    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final state = widget.viewModel.state;
        final oauthCfg = state.configForWallet(walletName, method: 'oauth');
        final imapCfg = state.configForWallet(walletName, method: 'imap');
        final oauthError = state.methodErrorFor(walletName, 'oauth');
        final imapError = state.methodErrorFor(walletName, 'imap');

        final oauthOk = (oauthCfg?.isConfigured ?? false) && oauthError == null;
        final imapOk = (imapCfg?.isConfigured ?? false) && imapError == null;
        final notiOk = state.notificationPermissionGranted;
        final activeCount =
            (oauthOk ? 1 : 0) + (imapOk ? 1 : 0) + (notiOk ? 1 : 0);

        final okColor = AppColors.incomeFor(context);
        final errColor = AppColors.expenseFor(context);
        final summaryColor = activeCount > 0 ? okColor : errColor;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: summaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: summaryColor.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    activeCount > 0
                        ? LucideIcons.layers
                        : LucideIcons.triangleAlert,
                    size: 14,
                    color: summaryColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      activeCount > 0
                          ? 'Đang kết hợp $activeCount/3 nguồn · Tự động lọc trùng'
                          : 'Chưa bật nguồn nào · Nên bật 1–3 nguồn để chuẩn nhất',
                      style: textTheme.labelSmall?.copyWith(
                        color: summaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const AppGap.xs(),
            Row(
              children: [
                Expanded(
                  child: _SyncSourceCard(
                    icon: LucideIcons.shieldCheck,
                    title: 'OAuth',
                    isHealthy: oauthOk,
                    statusLabel: oauthOk
                        ? 'Ổn định'
                        : (oauthError != null ? 'Lỗi' : 'Chưa bật'),
                    selected: _method == GmailConnectMethod.oauth,
                    onTap: () =>
                        setState(() => _method = GmailConnectMethod.oauth),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SyncSourceCard(
                    icon: LucideIcons.keyRound,
                    title: 'IMAP',
                    isHealthy: imapOk,
                    statusLabel: imapOk
                        ? 'Ổn định'
                        : (imapError != null ? 'Lỗi' : 'Chưa bật'),
                    selected: _method == GmailConnectMethod.imap,
                    onTap: () =>
                        setState(() => _method = GmailConnectMethod.imap),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SyncSourceCard(
                    icon: LucideIcons.bellRing,
                    title: 'Thông báo',
                    isHealthy: notiOk,
                    statusLabel: notiOk ? 'Ổn định' : 'Chưa bật',
                    selected: _method == GmailConnectMethod.notification,
                    onTap: () => setState(
                      () => _method = GmailConnectMethod.notification,
                    ),
                  ),
                ),
              ],
            ),
            if (state.gmailStatusMessage != null) ...[
              const AppGap.xs(),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                  state.gmailStatusMessage!,
                  style: textTheme.bodySmall,
                ),
              ),
            ],
            if (_method != GmailConnectMethod.notification) ...[
              const AppGap.sm(),
              WalletSyncDateRangePicker(
                walletName: walletName,
                selectedRange: state.dateRangeForWallet(walletName),
                isBusy: state.isSyncingGmail,
                onChanged: (range) => widget.viewModel.setWalletSyncDateRange(
                  walletName: walletName,
                  dateRange: range,
                ),
              ),
            ],
            const AppGap.sm(),
            switch (_method) {
              GmailConnectMethod.imap => _buildImap(
                  context,
                  walletName,
                  state,
                  imapCfg,
                  scheme,
                  textTheme,
                ),
              GmailConnectMethod.oauth => _buildOAuth(
                  context,
                  walletName,
                  state,
                  oauthCfg,
                  scheme,
                  textTheme,
                ),
              GmailConnectMethod.notification =>
                _buildNotification(context, state, scheme, textTheme),
            },
          ],
        );
      },
    );
  }

  Widget _buildImap(
    BuildContext context,
    String walletName,
    AutoSyncState state,
    ImapSyncConfig? walletCfg,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final isConnected =
        walletCfg != null && walletCfg.method == 'imap' && walletCfg.isConfigured;
    final selectedRange = state.dateRangeForWallet(walletName);
    if (isConnected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.circleCheck,
                size: 16,
                color: AppColors.incomeFor(context),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'IMAP: ${walletCfg.email}'
                  '${walletCfg.lastSyncAt != null ? ' · ${_formatSyncTime(walletCfg.lastSyncAt!)}' : ''}',
                  style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const AppGap.xs(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: state.isSyncingGmail
                  ? null
                  : () => widget.viewModel.syncGmailNow(
                        walletName: walletName,
                        method: 'imap',
                        dateRange: selectedRange,
                      ),
              icon: state.isSyncingGmail
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.refreshCw, size: 16),
              label: AppButtonLabel(
                state.isSyncingGmail
                    ? 'Đang quét...'
                    : (selectedRange != null
                        ? 'Đồng bộ $walletName (${selectedRange.formatShort()})'
                        : 'Đồng bộ $walletName ngay'),
              ),
            ),
          ),
          const AppGap.xs(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.isSyncingGmail
                      ? null
                      : () => widget.viewModel.previewWalletEmails(
                            walletName: walletName,
                            method: 'imap',
                            dateRange: selectedRange,
                          ),
                  icon: const Icon(LucideIcons.search, size: 15),
                  label: const AppButtonLabel('Kiểm tra thư'),
                ),
              ),
              const AppGap.xs(),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.isSyncingGmail
                      ? null
                      : () => widget.viewModel.disconnectGmail(
                            walletName: walletName,
                            method: 'imap',
                          ),
                  icon: const Icon(LucideIcons.unlink, size: 15),
                  label: const AppButtonLabel('Ngắt kết nối'),
                ),
              ),
            ],
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: 'Gmail nhận thư của $walletName',
            hintText: 'tenban@gmail.com',
            border: const OutlineInputBorder(),
          ),
        ),
        const AppGap.xs(),
        TextField(
          controller: _appPassCtrl,
          obscureText: _obscurePass,
          decoration: InputDecoration(
            labelText: 'Mật khẩu ứng dụng (16 ký tự)',
            hintText: 'xxxx xxxx xxxx xxxx',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscurePass = !_obscurePass),
              icon: Icon(
                _obscurePass ? LucideIcons.eye : LucideIcons.eyeOff,
                size: 18,
              ),
            ),
          ),
        ),
        const AppGap.xs(),
        InkWell(
          onTap: () => setState(() => _showGuide = !_showGuide),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Icon(LucideIcons.circleHelp, size: 15, color: scheme.primary),
                const SizedBox(width: 6),
                Text(
                  _showGuide
                      ? 'Ẩn hướng dẫn lấy Mật khẩu ứng dụng'
                      : 'Cách lấy Mật khẩu ứng dụng Google (30 giây)',
                  style: textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_showGuide) ...[
          const AppGap.xxs(),
          Text(
            '1. Mở Tài khoản Google -> Bảo mật -> bật Xác minh 2 bước.\n'
            '2. Tìm mục "Mật khẩu ứng dụng" (App passwords).\n'
            '3. Tạo mật khẩu mới đặt tên "CashFlow" -> dán mã 16 ký tự vào ô trên.',
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const AppGap.sm(),
        SizedBox(
          width: double.infinity,
          child: FilledButton.tonalIcon(
            onPressed: state.isSyncingGmail
                ? null
                : () => widget.viewModel.connectAndSyncGmail(
                      walletName: walletName,
                      email: _emailCtrl.text,
                      appPassword: _appPassCtrl.text,
                      dateRange: selectedRange,
                    ),
            icon: state.isSyncingGmail
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(LucideIcons.mailCheck, size: 16),
            label: AppButtonLabel(
              state.isSyncingGmail
                  ? 'Đang kết nối...'
                  : (selectedRange != null
                      ? 'Gắn Gmail & Quét (${selectedRange.formatShort()})'
                      : 'Gắn Gmail cho $walletName & Quét'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOAuth(
    BuildContext context,
    String walletName,
    AutoSyncState state,
    ImapSyncConfig? walletCfg,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final signedIn =
        walletCfg != null && walletCfg.method == 'oauth' && walletCfg.isConfigured;
    final selectedRange = state.dateRangeForWallet(walletName);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          signedIn
              ? 'Google OAuth: ${walletCfg.email}'
              : 'Yêu cầu tạo Android OAuth Client ID trên Google Cloud (package: com.xtsoft.cashflow · SHA-1: DF:10:D8:F2:38:59:16:E1:30:ED:B0:7C:04:47:FC:FB:BB:5D:DF:D0). Nếu chưa tạo, hãy dùng tab IMAP.',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const AppGap.sm(),
        if (signedIn) ...[
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: state.isSyncingGmail
                  ? null
                  : () => widget.viewModel.syncViaGoogleOAuth(
                        walletName: walletName,
                        dateRange: selectedRange,
                      ),
              icon: state.isSyncingGmail
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(LucideIcons.refreshCw, size: 16),
              label: AppButtonLabel(
                selectedRange != null
                    ? 'Quét $walletName (${selectedRange.formatShort()})'
                    : 'Quét $walletName ngay',
              ),
            ),
          ),
          const AppGap.xs(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.isSyncingGmail
                      ? null
                      : () => widget.viewModel.previewWalletEmails(
                            walletName: walletName,
                            method: 'oauth',
                            dateRange: selectedRange,
                          ),
                  icon: const Icon(LucideIcons.search, size: 15),
                  label: const AppButtonLabel('Kiểm tra thư'),
                ),
              ),
              const AppGap.xs(),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.isSyncingGmail
                      ? null
                      : () => widget.viewModel.disconnectGoogleOAuth(
                            walletName: walletName,
                          ),
                  icon: const Icon(LucideIcons.logOut, size: 15),
                  label: const AppButtonLabel('Đăng xuất'),
                ),
              ),
            ],
          ),
        ] else ...[
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: state.isSyncingGmail
                      ? null
                      : () => widget.viewModel.syncViaGoogleOAuth(
                            walletName: walletName,
                            dateRange: selectedRange,
                          ),
                  icon: state.isSyncingGmail
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(LucideIcons.logIn, size: 16),
                  label: AppButtonLabel(
                    selectedRange != null
                        ? 'Đăng nhập & Quét (${selectedRange.formatShort()})'
                        : 'Đăng nhập Google',
                  ),
                ),
              ),
              const AppGap.xs(),
              OutlinedButton(
                onPressed: () =>
                    setState(() => _method = GmailConnectMethod.imap),
                child: const AppButtonLabel('Dùng IMAP'),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildNotification(
    BuildContext context,
    AutoSyncState state,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          state.notificationPermissionGranted
              ? 'Đã bật quyền đọc thông báo. Khi app Gmail báo có thư mới từ Timo, MoMo, VCB..., CashFlow tự tách giao dịch ngay lập tức.'
              : 'Không cần đăng nhập Google: bật quyền đọc thông báo để CashFlow tự đọc thông báo email mới từ app Gmail.',
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (!state.notificationPermissionGranted) ...[
          const AppGap.sm(),
          SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: widget.viewModel.openNotificationPermissionSettings,
              icon: const Icon(LucideIcons.bellRing, size: 16),
              label: const Text('Bật quyền đọc thông báo'),
            ),
          ),
        ],
      ],
    );
  }
}

class _SyncSourceCard extends StatelessWidget {
  const _SyncSourceCard({
    required this.icon,
    required this.title,
    required this.isHealthy,
    required this.statusLabel,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final bool isHealthy;
  final String statusLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final statusColor = isHealthy
        ? AppColors.incomeFor(context)
        : AppColors.expenseFor(context);

    return Material(
      color: selected
          ? statusColor.withValues(alpha: 0.08)
          : scheme.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs + 2,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: selected
                  ? statusColor
                  : statusColor.withValues(alpha: 0.35),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 15, color: statusColor),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: statusColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                statusLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelSmall?.copyWith(
                  color: statusColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 10.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
