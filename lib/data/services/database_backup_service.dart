import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/database/app_database.dart';

class AppBackupInfo {
  const AppBackupInfo({
    required this.filePath,
    required this.fileName,
    required this.createdAt,
    required this.sizeBytes,
    required this.isJson,
    this.appVersion,
    this.schemaVersion,
    this.entryCount,
  });

  final String filePath;
  final String fileName;
  final DateTime createdAt;
  final int sizeBytes;
  final bool isJson;
  final String? appVersion;
  final int? schemaVersion;
  final int? entryCount;
}

class BackupCreationResult {
  const BackupCreationResult({
    required this.backupDir,
    this.jsonPath,
    this.sqlitePath,
    this.downloadsPath,
    required this.entryCount,
  });

  final String backupDir;
  final String? jsonPath;
  final String? sqlitePath;
  final String? downloadsPath;
  final int entryCount;
}

/// Creates schema-resilient pre-update backups (JSON + SQLite snapshot) and
/// supports restoring them if a newer version introduces schema regressions.
class DatabaseBackupService {
  DatabaseBackupService({
    AppDatabase? database,
    Future<String> Function()? backupDirResolver,
    Future<String?> Function(String fileName, String content)? downloadsSaver,
    Future<bool> Function(String fileName, String content)? externalExporter,
    Future<String?> Function()? externalImporter,
  }) : _database = database ?? AppDatabase.instance,
       _backupDirResolver = backupDirResolver,
       _downloadsSaver = downloadsSaver,
       _externalExporter = externalExporter,
       _externalImporter = externalImporter;

  static const _channel = MethodChannel('com.xtsoft.cashflow/notifications');

  final AppDatabase _database;
  final Future<String> Function()? _backupDirResolver;
  final Future<String?> Function(String fileName, String content)? _downloadsSaver;
  final Future<bool> Function(String fileName, String content)? _externalExporter;
  final Future<String?> Function()? _externalImporter;

  static const _backupTables = <String>[
    'cash_entries',
    'budgets',
    'categories',
    'tags',
    'wallets',
    'app_settings',
    'bank_import_events',
    'pending_import_drafts',
  ];

  static const int _maxBackupSets = 5;

  Future<String> resolveBackupDir() async {
    if (_backupDirResolver != null) {
      return _backupDirResolver();
    }
    final dbPath = await _database.getDatabasePath();
    final dbDir = p.dirname(dbPath);
    return p.join(dbDir, 'cashflow_backups');
  }

  Future<Result<BackupCreationResult, Exception>> createPreUpdateBackup({
    required String appVersion,
  }) async {
    try {
      final db = await _database.database;
      await _database.checkpointWal();

      final backupDirPath = await resolveBackupDir();
      final backupDir = Directory(backupDirPath);
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }

      final now = DateTime.now();
      final stamp = _formatTimestamp(now);
      final safeVer = appVersion.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');

      // 1. Portable JSON snapshot (resilient across schema changes).
      final tablesData = <String, List<Map<String, Object?>>>{};
      var entryCount = 0;
      for (final table in _backupTables) {
        try {
          final rows = await db.query(table);
          tablesData[table] = rows;
          if (table == 'cash_entries') {
            entryCount = rows.length;
          }
        } catch (_) {
          // Table may not exist in older schemas.
        }
      }

      final payload = <String, Object?>{
        'format': 'cashflow_backup_v1',
        'appVersion': appVersion,
        'schemaVersion': AppDatabase.currentSchemaVersion,
        'createdAt': now.toIso8601String(),
        'entryCount': entryCount,
        'tables': tablesData,
      };

      final fileName = 'cashflow_pre_update_v${safeVer}_$stamp.json';
      final jsonPath = p.join(backupDirPath, fileName);
      final encodedJson = jsonEncode(payload);
      await File(jsonPath).writeAsString(encodedJson);

      // Best-effort copy to public Downloads/CashFlow_Backups/ so it survives
      // app uninstall / downgrade on Android 10+.
      final downloadsPath = await _saveToDownloadsBestEffort(
        fileName,
        encodedJson,
      );

      // 2. Raw SQLite file snapshot (if file-backed).
      String? sqliteBackupPath;
      final dbPath = await _database.getDatabasePath();
      if (dbPath != ':memory:' && await File(dbPath).exists()) {
        sqliteBackupPath = p.join(
          backupDirPath,
          'cashflow_pre_update_v${safeVer}_$stamp.db',
        );
        await File(dbPath).copy(sqliteBackupPath);
      }

      await _pruneOldBackups(backupDir);

      return Ok(
        BackupCreationResult(
          backupDir: backupDirPath,
          jsonPath: jsonPath,
          sqlitePath: sqliteBackupPath,
          downloadsPath: downloadsPath,
          entryCount: entryCount,
        ),
      );
    } catch (e) {
      return Err(Exception('Không thể tạo bản sao lưu trước cập nhật: $e'));
    }
  }

  Future<List<AppBackupInfo>> listBackups() async {
    try {
      final dirPath = await resolveBackupDir();
      final dir = Directory(dirPath);
      if (!await dir.exists()) return const [];

      final results = <AppBackupInfo>[];
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        final isJson = name.endsWith('.json');
        final isDb = name.endsWith('.db');
        if (!isJson && !isDb) continue;

        final stat = await entity.stat();
        String? appVersion;
        int? schemaVersion;
        int? entryCount;
        DateTime createdAt = stat.modified;

        if (isJson) {
          try {
            final raw = await entity.readAsString();
            final decoded = jsonDecode(raw);
            if (decoded is Map<String, dynamic>) {
              appVersion = decoded['appVersion'] as String?;
              schemaVersion = (decoded['schemaVersion'] as num?)?.toInt();
              entryCount = (decoded['entryCount'] as num?)?.toInt();
              final createdRaw = decoded['createdAt'] as String?;
              if (createdRaw != null) {
                createdAt = DateTime.tryParse(createdRaw) ?? createdAt;
              }
            }
          } catch (_) {}
        }

        results.add(
          AppBackupInfo(
            filePath: entity.path,
            fileName: name,
            createdAt: createdAt,
            sizeBytes: stat.size,
            isJson: isJson,
            appVersion: appVersion,
            schemaVersion: schemaVersion,
            entryCount: entryCount,
          ),
        );
      }

      results.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return results;
    } catch (_) {
      return const [];
    }
  }

  Future<Result<int, Exception>> restoreFromJsonBackup(String jsonPath) async {
    try {
      final file = File(jsonPath);
      if (!await file.exists()) {
        return Err(Exception('Không tìm thấy tệp sao lưu.'));
      }
      final raw = await file.readAsString();
      return await restoreFromJsonContent(raw);
    } catch (e) {
      return Err(Exception('Khôi phục bản sao lưu thất bại: $e'));
    }
  }

  Future<Result<int, Exception>> restoreFromJsonContent(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic> || decoded['tables'] is! Map) {
        return Err(Exception('Tệp sao lưu không đúng định dạng của CashFlow.'));
      }

      final tablesMap = decoded['tables'] as Map<String, dynamic>;
      final db = await _database.database;
      var restoredEntries = 0;

      await db.transaction((txn) async {
        for (final table in _backupTables) {
          final rawRows = tablesMap[table];
          if (rawRows is! List) continue;

          // Inspect target table columns so older/newer schema columns never crash restore.
          final tableInfo = await txn.rawQuery('PRAGMA table_info($table)');
          if (tableInfo.isEmpty) continue;
          final validColumns = <String>{};
          final requiredDefaults = <String, Object>{};
          for (final col in tableInfo) {
            final name = col['name'] as String?;
            if (name == null) continue;
            validColumns.add(name);
            final notNull = (col['notnull'] as num?)?.toInt() == 1;
            final hasDefault = col['dflt_value'] != null;
            final isPk = (col['pk'] as num?)?.toInt() == 1;
            if (notNull && !hasDefault && !isPk) {
              final type = (col['type'] as String? ?? '').toUpperCase();
              if (type.contains('INT') || type.contains('REAL') || type.contains('NUM')) {
                requiredDefaults[name] = 0;
              } else {
                requiredDefaults[name] = '';
              }
            }
          }

          await txn.delete(table);
          for (final item in rawRows) {
            if (item is! Map) continue;
            final filtered = <String, Object?>{};
            for (final entry in item.entries) {
              final key = entry.key.toString();
              if (validColumns.contains(key)) {
                filtered[key] = entry.value;
              }
            }
            for (final req in requiredDefaults.entries) {
              if (!filtered.containsKey(req.key) || filtered[req.key] == null) {
                filtered[req.key] = req.value;
              }
            }
            if (filtered.isEmpty) continue;
            await txn.insert(
              table,
              filtered,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
            if (table == 'cash_entries') {
              restoredEntries++;
            }
          }
        }
      });

      _database.notifyLedgerWrite();
      return Ok(restoredEntries);
    } catch (e) {
      return Err(Exception('Khôi phục bản sao lưu thất bại: $e'));
    }
  }

  Future<Result<bool, Exception>> exportBackupToDevice(String jsonPath) async {
    try {
      final file = File(jsonPath);
      if (!await file.exists()) {
        return Err(Exception('Không tìm thấy tệp sao lưu để xuất.'));
      }
      final fileName = p.basename(jsonPath);
      final content = await file.readAsString();
      if (_externalExporter != null) {
        final ok = await _externalExporter(fileName, content);
        return Ok(ok);
      }
      if (!Platform.isAndroid) {
        return Err(Exception('Chỉ hỗ trợ xuất tệp qua hộp thoại trên Android.'));
      }
      final saved = await _channel.invokeMethod<bool>('exportBackupJson', {
        'fileName': fileName,
        'content': content,
      });
      return Ok(saved == true);
    } catch (e) {
      return Err(Exception('Xuất tệp sao lưu thất bại: $e'));
    }
  }

  Future<Result<int?, Exception>> importAndRestoreFromDevice() async {
    try {
      String? content;
      if (_externalImporter != null) {
        content = await _externalImporter();
      } else if (Platform.isAndroid) {
        content = await _channel.invokeMethod<String>('pickBackupJson');
      } else {
        return Err(Exception('Chỉ hỗ trợ chọn tệp sao lưu trên Android.'));
      }
      if (content == null || content.trim().isEmpty) {
        return const Ok(null);
      }
      final res = await restoreFromJsonContent(content);
      return switch (res) {
        Ok(:final value) => Ok(value),
        Err(:final error) => Err(error),
      };
    } catch (e) {
      return Err(Exception('Nhập tệp sao lưu thất bại: $e'));
    }
  }

  Future<Result<void, Exception>> restoreFromSqliteSnapshot(
    String sqlitePath,
  ) async {
    try {
      final source = File(sqlitePath);
      if (!await source.exists()) {
        return Err(Exception('Không tìm thấy bản sao lưu dữ liệu.'));
      }
      final dbPath = await _database.getDatabasePath();
      if (dbPath == ':memory:') {
        return Err(Exception('Không thể khôi phục dữ liệu tạm thời.'));
      }
      await _database.close();
      for (final suffix in const ['', '-wal', '-shm']) {
        final target = File('$dbPath$suffix');
        if (await target.exists()) {
          await target.delete();
        }
      }
      await source.copy(dbPath);
      _database.clearOpenError();
      await _database.database;
      _database.notifyLedgerWrite();
      return const Ok(null);
    } catch (e) {
      return Err(Exception('Khôi phục bản sao lưu thất bại: $e'));
    }
  }

  Future<String?> _saveToDownloadsBestEffort(
    String fileName,
    String content,
  ) async {
    try {
      if (_downloadsSaver != null) {
        return await _downloadsSaver(fileName, content);
      }
      if (!Platform.isAndroid) return null;
      return await _channel.invokeMethod<String>('saveBackupToDownloads', {
        'fileName': fileName,
        'content': content,
      });
    } catch (_) {
      return null;
    }
  }

  Future<void> _pruneOldBackups(Directory dir) async {
    try {
      final jsonFiles = <File>[];
      final dbFiles = <File>[];
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        if (entity.path.endsWith('.json')) {
          jsonFiles.add(entity);
        } else if (entity.path.endsWith('.db')) {
          dbFiles.add(entity);
        }
      }
      jsonFiles.sort((a, b) => b.path.compareTo(a.path));
      dbFiles.sort((a, b) => b.path.compareTo(a.path));
      for (final old in jsonFiles.skip(_maxBackupSets)) {
        await old.delete();
      }
      for (final old in dbFiles.skip(_maxBackupSets)) {
        await old.delete();
      }
    } catch (_) {}
  }

  String _formatTimestamp(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$y$m${d}_$hh$mm$ss';
  }
}
