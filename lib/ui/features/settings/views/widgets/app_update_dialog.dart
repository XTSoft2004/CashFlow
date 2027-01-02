import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/data/services/app_update_service.dart';
import 'package:cash_flow/data/services/database_backup_service.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/molecules/app_dialog.dart';

enum _UpdatePhase {
  prompt,
  backingUp,
  downloading,
  needsInstallPermission,
  installing,
  error,
}

class AppUpdateDialog extends StatefulWidget {
  const AppUpdateDialog({
    super.key,
    required this.currentInfo,
    required this.release,
    required this.updateService,
    this.backupService,
    this.saveSkipDecision = true,
  });

  final CurrentAppInfo currentInfo;
  final AppReleaseInfo release;
  final AppUpdateService updateService;
  final DatabaseBackupService? backupService;
  final bool saveSkipDecision;

  static Future<void> show(
    BuildContext context, {
    required CurrentAppInfo currentInfo,
    required AppReleaseInfo release,
    required AppUpdateService updateService,
    DatabaseBackupService? backupService,
    bool saveSkipDecision = true,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AppUpdateDialog(
        currentInfo: currentInfo,
        release: release,
        updateService: updateService,
        backupService: backupService,
        saveSkipDecision: saveSkipDecision,
      ),
    );
  }

  @override
  State<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends State<AppUpdateDialog> {
  _UpdatePhase _phase = _UpdatePhase.prompt;
  bool _autoBackup = true;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedApkPath;
  String? _backupSummary;
  String? _errorMessage;

  Future<void> _onSkip() async {
    if (widget.saveSkipDecision) {
      await widget.updateService.skipVersion(widget.release.tagName);
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _onStartUpdate() async {
    setState(() {
      _errorMessage = null;
      _phase = _autoBackup && widget.backupService != null
          ? _UpdatePhase.backingUp
          : _UpdatePhase.downloading;
    });

    if (_autoBackup && widget.backupService != null) {
      final backupResult = await widget.backupService!.createPreUpdateBackup(
        appVersion: widget.currentInfo.version.semanticLabel,
      );
      if (!mounted) return;
      switch (backupResult) {
        case Ok(:final value):
          _backupSummary = value.downloadsPath != null
              ? 'Đã sao lưu ${value.entryCount} giao dịch (kèm bản dự phòng tại ${value.downloadsPath}).'
              : 'Đã sao lưu ${value.entryCount} giao dịch.';
        case Err(:final error):
          setState(() {
            _phase = _UpdatePhase.error;
            _errorMessage = error.toString();
          });
          return;
      }
    }

    if (!mounted) return;
    setState(() {
      _phase = _UpdatePhase.downloading;
      _receivedBytes = 0;
      _totalBytes = widget.release.apkSizeBytes ?? 0;
    });

    final downloadResult = await widget.updateService.downloadApk(
      widget.release,
      onProgress: (received, total) {
        if (!mounted) return;
        setState(() {
          _receivedBytes = received;
          if (total > 0) _totalBytes = total;
        });
      },
    );

    if (!mounted) return;
    switch (downloadResult) {
      case Ok(:final value):
        _downloadedApkPath = value;
      case Err(:final error):
        setState(() {
          _phase = _UpdatePhase.error;
          _errorMessage = error.toString();
        });
        return;
    }

    await _tryInstallDownloadedApk();
  }

  Future<void> _tryInstallDownloadedApk() async {
    final apkPath = _downloadedApkPath;
    if (apkPath == null) return;

    final canInstall = await widget.updateService.canInstallPackages();
    if (!mounted) return;
    if (!canInstall) {
      setState(() => _phase = _UpdatePhase.needsInstallPermission);
      return;
    }

    setState(() => _phase = _UpdatePhase.installing);
    final launched = await widget.updateService.installApk(apkPath);
    if (!mounted) return;
    if (launched) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _phase = _UpdatePhase.error;
        _errorMessage =
            'Không thể mở trình cài đặt. Vui lòng kiểm tra lại quyền cài đặt ứng dụng trên thiết bị.';
      });
    }
  }

  String _formatMb(int bytes) {
    if (bytes <= 0) return '0.0 MB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AppDialog(
      title: 'Có phiên bản mới ${widget.release.tagName}',
      icon: LucideIcons.download,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _VersionBadgeRow(
            currentVersion: widget.currentInfo.version.displayLabel,
            targetVersion: widget.release.version.displayLabel,
            apkSizeLabel: widget.release.apkSizeBytes != null
                ? _formatMb(widget.release.apkSizeBytes!)
                : null,
          ),
          const AppGap.sm(),
          if (_phase == _UpdatePhase.prompt) ...[
            if (widget.release.hasSchemaWarning) ...[
              _SchemaWarningBanner(
                message:
                    widget.release.schemaWarningDetail ??
                    'Phiên bản mới có thay đổi cấu trúc dữ liệu. Bạn nên bật sao lưu tự động trước khi cập nhật.',
              ),
              const AppGap.sm(),
            ],
            if (widget.release.releaseNotes.isNotEmpty) ...[
              Text(
                'Nội dung cập nhật',
                style: textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const AppGap.xs(),
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 160),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    widget.release.releaseNotes,
                    style: textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface,
                      height: 1.4,
                    ),
                  ),
                ),
              ),
              const AppGap.sm(),
            ],
            if (widget.backupService != null)
              Container(
                decoration: BoxDecoration(
                  color: AppColors.income.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(
                    color: AppColors.income.withValues(alpha: 0.25),
                  ),
                ),
                child: CheckboxListTile(
                  value: _autoBackup,
                  onChanged: (v) => setState(() => _autoBackup = v ?? true),
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    'Sao lưu dữ liệu trước khi cập nhật',
                    style: textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'Tự động lưu bản dự phòng để khôi phục lại dữ liệu khi cần.',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
          if (_phase == _UpdatePhase.backingUp) ...[
            const LinearProgressIndicator(),
            const AppGap.sm(),
            Text(
              'Đang tạo bản sao lưu dữ liệu...',
              style: textTheme.bodySmall,
            ),
          ],
          if (_phase == _UpdatePhase.downloading) ...[
            if (_backupSummary != null) ...[
              Text(
                _backupSummary!,
                style: textTheme.labelSmall?.copyWith(color: AppColors.income),
              ),
              const AppGap.xs(),
            ],
            LinearProgressIndicator(
              value: _totalBytes > 0
                  ? (_receivedBytes / _totalBytes).clamp(0.0, 1.0)
                  : null,
            ),
            const AppGap.xs(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Đang tải bản cập nhật...',
                  style: textTheme.bodySmall,
                ),
                Text(
                  _totalBytes > 0
                      ? '${_formatMb(_receivedBytes)} / ${_formatMb(_totalBytes)}'
                      : _formatMb(_receivedBytes),
                  style: textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
          if (_phase == _UpdatePhase.needsInstallPermission) ...[
            Text(
              'Đã tải xong gói cập nhật. Vui lòng cấp quyền "Cài đặt ứng dụng không rõ nguồn gốc" cho CashFlow để tiếp tục.',
              style: textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ],
          if (_phase == _UpdatePhase.installing) ...[
            const LinearProgressIndicator(),
            const AppGap.sm(),
            Text(
              'Đang mở trình cài đặt Android...',
              style: textTheme.bodySmall,
            ),
          ],
          if (_phase == _UpdatePhase.error) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                _errorMessage ?? 'Đã xảy ra lỗi khi cập nhật.',
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: _buildActions(),
    );
  }

  List<AppDialogAction> _buildActions() {
    switch (_phase) {
      case _UpdatePhase.prompt:
        return [
          AppDialogAction(
            label: 'Bỏ qua',
            onPressed: _onSkip,
          ),
          AppDialogAction(
            label: 'Cập nhật',
            isPrimary: true,
            onPressed: _onStartUpdate,
          ),
        ];
      case _UpdatePhase.backingUp:
      case _UpdatePhase.downloading:
      case _UpdatePhase.installing:
        return const [];
      case _UpdatePhase.needsInstallPermission:
        return [
          AppDialogAction(
            label: 'Để sau',
            onPressed: () => Navigator.of(context).pop(),
          ),
          AppDialogAction(
            label: 'Cấp quyền',
            onPressed: () async {
              await widget.updateService.openInstallPackagesSettings();
            },
          ),
          AppDialogAction(
            label: 'Cài đặt ngay',
            isPrimary: true,
            onPressed: _tryInstallDownloadedApk,
          ),
        ];
      case _UpdatePhase.error:
        return [
          AppDialogAction(
            label: 'Đóng',
            onPressed: () => Navigator.of(context).pop(),
          ),
          AppDialogAction(
            label: 'Thử lại',
            isPrimary: true,
            onPressed: _onStartUpdate,
          ),
        ];
    }
  }
}

class _VersionBadgeRow extends StatelessWidget {
  const _VersionBadgeRow({
    required this.currentVersion,
    required this.targetVersion,
    this.apkSizeLabel,
  });

  final String currentVersion;
  final String targetVersion;
  final String? apkSizeLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            currentVersion,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        Icon(
          LucideIcons.arrowRight,
          size: 14,
          color: scheme.onSurfaceVariant,
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Text(
            targetVersion,
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (apkSizeLabel != null)
          Text(
            '• $apkSizeLabel',
            style: textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

class _SchemaWarningBanner extends StatelessWidget {
  const _SchemaWarningBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: scheme.errorContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: scheme.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            LucideIcons.triangleAlert,
            size: 18,
            color: scheme.error,
          ),
          const AppGap.xs(),
          Expanded(
            child: Text(
              message,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurface,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
