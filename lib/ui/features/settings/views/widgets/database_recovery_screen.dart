import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/services/database_backup_service.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';

/// Full-screen safety net shown when [AppDatabase] encounters an unrecoverable
/// schema migration or corruption error on startup.
class DatabaseRecoveryScreen extends StatefulWidget {
  const DatabaseRecoveryScreen({
    super.key,
    required this.issue,
    required this.database,
    required this.backupService,
  });

  final DatabaseOpenIssue issue;
  final AppDatabase database;
  final DatabaseBackupService backupService;

  @override
  State<DatabaseRecoveryScreen> createState() => _DatabaseRecoveryScreenState();
}

class _DatabaseRecoveryScreenState extends State<DatabaseRecoveryScreen> {
  bool _busy = false;
  String? _statusMessage;
  List<AppBackupInfo> _backups = const [];

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    final list = await widget.backupService.listBackups();
    if (!mounted) return;
    setState(() {
      _backups = list;
    });
  }

  Future<void> _restoreFromFile() async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      await widget.database.resetDatabaseForRecovery();
      final res = await widget.backupService.importAndRestoreFromDevice();
      if (!mounted) return;
      switch (res) {
        case Ok(:final value):
          if (value == null) {
            setState(() {
              _busy = false;
              _statusMessage = 'Đã hủy chọn tệp sao lưu.';
            });
          } else {
            widget.database.clearOpenError();
          }
        case Err(:final error):
          setState(() {
            _busy = false;
            _statusMessage = error.toString();
          });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = 'Không thể khôi phục từ tệp sao lưu: $e';
      });
    }
  }

  Future<void> _restoreInternalBackup(AppBackupInfo backup) async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      if (backup.isJson) {
        await widget.database.resetDatabaseForRecovery();
        final res = await widget.backupService.restoreFromJsonBackup(
          backup.filePath,
        );
        if (!mounted) return;
        switch (res) {
          case Ok():
            widget.database.clearOpenError();
          case Err(:final error):
            setState(() {
              _busy = false;
              _statusMessage = error.toString();
            });
        }
      } else {
        final res = await widget.backupService.restoreFromSqliteSnapshot(
          backup.filePath,
        );
        if (!mounted) return;
        switch (res) {
          case Ok():
            widget.database.clearOpenError();
          case Err(:final error):
            setState(() {
              _busy = false;
              _statusMessage = error.toString();
            });
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = 'Khôi phục thất bại: $e';
      });
    }
  }

  Future<void> _resetFreshDatabase() async {
    setState(() {
      _busy = true;
      _statusMessage = null;
    });
    try {
      await widget.database.resetDatabaseForRecovery();
      if (!mounted) return;
      widget.database.clearOpenError();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _statusMessage = 'Không thể khởi tạo lại dữ liệu: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final jsonBackups = _backups.where((b) => b.isJson).toList();

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    LucideIcons.databaseBackup,
                    size: 52,
                    color: scheme.error,
                  ),
                  const AppGap.md(),
                  Text(
                    'Cần khôi phục dữ liệu',
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const AppGap.xs(),
                  Text(
                    widget.issue.message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const AppGap.md(),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: scheme.error.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      widget.issue.error.toString(),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  if (_statusMessage != null) ...[
                    const AppGap.sm(),
                    Text(
                      _statusMessage!,
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const AppGap.lg(),
                  FilledButton.icon(
                    onPressed: _busy ? null : _restoreFromFile,
                    icon: const Icon(LucideIcons.folderOpen),
                    label: const Text('Chọn tệp sao lưu từ máy'),
                  ),
                  if (jsonBackups.isNotEmpty) ...[
                    const AppGap.sm(),
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () => _restoreInternalBackup(jsonBackups.first),
                      icon: const Icon(LucideIcons.history),
                      label: Text(
                        'Khôi phục bản gần nhất (${jsonBackups.first.entryCount ?? 0} giao dịch)',
                      ),
                    ),
                  ],
                  const AppGap.sm(),
                  TextButton(
                    onPressed: _busy ? null : _resetFreshDatabase,
                    child: const Text(
                      'Khởi tạo lại dữ liệu mới (vẫn giữ bản cũ)',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
