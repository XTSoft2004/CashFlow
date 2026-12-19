import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/sqlite_cash_entry_repository.dart';
import 'package:cash_flow/data/services/app_update_service.dart';
import 'package:cash_flow/data/services/database_backup_service.dart';
import 'package:cash_flow/domain/models/cash_entry.dart';

T _unwrap<T>(Result<T, Exception> res) =>
    res.when(ok: (v) => v, err: (e) => throw e);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  group('AppVersion & AppReleaseInfo', () {
    test('tryParse parses semantic versions with v prefix, build, and suffix', () {
      final v1 = AppVersion.tryParse('v1.2.3+14');
      expect(v1, isNotNull);
      expect(v1!.major, 1);
      expect(v1.minor, 2);
      expect(v1.patch, 3);
      expect(v1.build, 14);
      expect(v1.semanticLabel, '1.2.3');
      expect(v1.displayLabel, 'v1.2.3+14');

      final v2 = AppVersion.tryParse('1.3.0-beta.1');
      expect(v2, isNotNull);
      expect(v2!.isNewerThan(v1), isTrue);
      expect(v1.isNewerThan(v2), isFalse);

      final v1Same = AppVersion.tryParse('1.2.3+15');
      expect(v1Same!.isNewerThan(v1), isTrue);
      expect(AppVersion.tryParse('invalid'), isNull);
    });

    test('fromGitHubJson extracts APK asset and schema warning', () {
      final info = AppReleaseInfo.fromGitHubJson({
        'tag_name': 'v1.4.0',
        'name': 'CashFlow 1.4.0',
        'body': 'Cập nhật lớn.\nLưu ý: schema v9 migration.',
        'html_url': 'https://github.com/XTSoft2004/CashFlow/releases/tag/v1.4.0',
        'published_at': '2026-04-01T10:00:00Z',
        'assets': [
          {
            'name': 'app-release.apk',
            'size': 25165824,
            'browser_download_url':
                'https://github.com/XTSoft2004/CashFlow/releases/download/v1.4.0/app-release.apk',
          },
        ],
      });

      expect(info, isNotNull);
      expect(info!.version.semanticLabel, '1.4.0');
      expect(info.apkFileName, 'app-release.apk');
      expect(info.apkSizeBytes, 25165824);
      expect(info.apkDownloadUrl, contains('app-release.apk'));
      expect(info.hasSchemaWarning, isTrue);
    });
  });

  group('DatabaseBackupService', () {
    late Directory tempDir;
    late AppDatabase db;
    late DatabaseBackupService backupService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('cashflow_backup_test_');
      final dbPath = p.join(tempDir.path, 'cashflow_test.db');
      db = AppDatabase(factory: databaseFactoryFfi, dbPath: dbPath);
      await db.database;
      backupService = DatabaseBackupService(
        database: db,
        backupDirResolver: () async => p.join(tempDir.path, 'backups'),
      );
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('createPreUpdateBackup saves JSON + SQLite and restoreFromJsonBackup recovers deleted entries', () async {
      final repo = SqliteCashEntryRepository(database: db);
      final entry = CashEntry(
        id: 'tx_backup_1',
        title: 'Cà phê sáng',
        amount: 45000,
        type: CashEntryType.expense,
        category: 'Ăn uống',
        walletName: 'Tiền mặt',
        occurredAt: DateTime(2026, 4, 1, 8, 30),
        note: 'Test backup',
      );
      _unwrap<void>(await repo.addEntry(entry));

      final created = _unwrap(
        await backupService.createPreUpdateBackup(appVersion: '1.0.0'),
      );
      expect(created.entryCount, 1);
      expect(created.jsonPath, isNotNull);
      expect(File(created.jsonPath!).existsSync(), isTrue);
      expect(created.sqlitePath, isNotNull);
      expect(File(created.sqlitePath!).existsSync(), isTrue);

      final backups = await backupService.listBackups();
      final jsonBackups = backups.where((b) => b.isJson).toList();
      expect(jsonBackups.length, 1);
      expect(jsonBackups.first.entryCount, 1);
      expect(jsonBackups.first.appVersion, '1.0.0');

      // Delete the entry, verify it is gone, then restore from JSON backup.
      _unwrap<void>(await repo.deleteEntry('tx_backup_1'));
      expect(_unwrap<List<CashEntry>>(await repo.fetchEntries()), isEmpty);

      final restoredCount = _unwrap(
        await backupService.restoreFromJsonBackup(created.jsonPath!),
      );
      expect(restoredCount, 1);

      final restoredEntries = _unwrap<List<CashEntry>>(
        await repo.fetchEntries(),
      );
      expect(restoredEntries.length, 1);
      expect(restoredEntries.first.id, 'tx_backup_1');
      expect(restoredEntries.first.title, 'Cà phê sáng');
      expect(restoredEntries.first.amount, 45000);
    });

    test('createPreUpdateBackup copies to Downloads and export/import roundtrips', () async {
      final tempDir = await Directory.systemTemp.createTemp('cf_backup_ext_');
      addTearDown(() => tempDir.delete(recursive: true));

      final dbPath = p.join(tempDir.path, 'cashflow.db');
      final backupDir = p.join(tempDir.path, 'backups');
      final appDb = AppDatabase(factory: databaseFactoryFfi, dbPath: dbPath);
      addTearDown(appDb.close);

      String? savedToDownloadsName;
      String? exportedJsonContent;

      final backupService = DatabaseBackupService(
        database: appDb,
        backupDirResolver: () async => backupDir,
        downloadsSaver: (fileName, content) async {
          savedToDownloadsName = fileName;
          return 'Download/CashFlow_Backups/$fileName';
        },
        externalExporter: (fileName, content) async {
          exportedJsonContent = content;
          return true;
        },
        externalImporter: () async => exportedJsonContent,
      );

      final repo = SqliteCashEntryRepository(database: appDb);
      _unwrap<void>(
        await repo.addEntry(
          CashEntry(
            id: 'tx_ext_1',
            title: 'Ăn trưa',
            amount: 65000,
            type: CashEntryType.expense,
            category: 'food',
            occurredAt: DateTime(2026, 4, 20, 12, 0),
            walletName: 'Ví tiền mặt',
            source: CashEntrySource.manual,
          ),
        ),
      );

      final created = _unwrap(
        await backupService.createPreUpdateBackup(appVersion: '1.0.7'),
      );
      expect(savedToDownloadsName, isNotNull);
      expect(created.downloadsPath, 'Download/CashFlow_Backups/$savedToDownloadsName');

      final exported = _unwrap(
        await backupService.exportBackupToDevice(created.jsonPath!),
      );
      expect(exported, isTrue);
      expect(exportedJsonContent, isNotNull);

      _unwrap<void>(await repo.deleteEntry('tx_ext_1'));
      expect(_unwrap<List<CashEntry>>(await repo.fetchEntries()), isEmpty);

      final importedCount = _unwrap(
        await backupService.importAndRestoreFromDevice(),
      );
      expect(importedCount, 1);
      final restored = _unwrap<List<CashEntry>>(await repo.fetchEntries());
      expect(restored.single.id, 'tx_ext_1');
    });

    test('restoreFromJsonContent fills safe defaults for new NOT NULL columns', () async {
      final tempDir = await Directory.systemTemp.createTemp('cf_schema_notnull_');
      addTearDown(() => tempDir.delete(recursive: true));

      final dbPath = p.join(tempDir.path, 'cashflow.db');
      final appDb = AppDatabase(factory: databaseFactoryFfi, dbPath: dbPath);
      addTearDown(appDb.close);

      final db = await appDb.database;
      // Simulate a future schema adding a strict NOT NULL column without DEFAULT.
      await db.execute(
        'ALTER TABLE cash_entries ADD COLUMN new_strict_flag INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE wallets ADD COLUMN new_strict_note TEXT',
      );

      const oldBackupJson = '''
      {
        "format": "cashflow_backup_v1",
        "appVersion": "1.0.7",
        "schemaVersion": 4,
        "tables": {
          "cash_entries": [
            {
              "id": "tx_old_1",
              "title": "Dữ liệu bản cũ",
              "amount": 120000,
              "type": "expense",
              "category": "food",
              "occurred_at": "2026-04-20T09:00:00.000",
              "photo_paths": "[]",
              "wallet_name": "Ví tiền mặt",
              "tags": "[]",
              "source": "manual",
              "is_pending": 0,
              "removed_legacy_col": "ignored"
            }
          ]
        }
      }
      ''';

      final backupService = DatabaseBackupService(database: appDb);
      final count = _unwrap(
        await backupService.restoreFromJsonContent(oldBackupJson),
      );
      expect(count, 1);

      final rows = await db.query('cash_entries', where: 'id = ?', whereArgs: ['tx_old_1']);
      expect(rows.length, 1);
      expect(rows.first['title'], 'Dữ liệu bản cũ');
    });

    test('broken _onUpgrade sets openIssueNotifier and resetDatabaseForRecovery recovers', () async {
      final tempDir = await Directory.systemTemp.createTemp('cf_broken_mig_');
      addTearDown(() => tempDir.delete(recursive: true));

      final dbPath = p.join(tempDir.path, 'cashflow.db');
      final backupDir = p.join(tempDir.path, 'backups');

      // 1. Create an older v3 database with a transaction and a JSON backup.
      final oldRawDb = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE cash_entries (
                id TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                amount INTEGER NOT NULL,
                type TEXT NOT NULL,
                category TEXT NOT NULL,
                occurred_at TEXT NOT NULL,
                note TEXT,
                photo_paths TEXT NOT NULL,
                latitude REAL,
                longitude REAL,
                location_name TEXT,
                wallet_name TEXT NOT NULL,
                tags TEXT NOT NULL,
                source TEXT NOT NULL,
                is_pending INTEGER NOT NULL DEFAULT 0
              )
            ''');
          },
        ),
      );
      await oldRawDb.close();

      // 2. Open with a simulated broken _onUpgrade.
      final brokenDb = AppDatabase(
        factory: databaseFactoryFfi,
        dbPath: dbPath,
        onUpgradeOverride: (db, oldV, newV) async {
          throw Exception('Simulated broken schema migration SQL');
        },
      );
      addTearDown(brokenDb.close);

      await expectLater(brokenDb.database, throwsException);
      expect(brokenDb.openIssueNotifier.value, isNotNull);

      // 3. Recovery resets DB cleanly and clears the issue.
      await brokenDb.resetDatabaseForRecovery();
      expect(brokenDb.openIssueNotifier.value, isNull);

      final backupService = DatabaseBackupService(
        database: brokenDb,
        backupDirResolver: () async => backupDir,
      );
      final count = _unwrap(
        await backupService.restoreFromJsonContent('''
        {
          "format": "cashflow_backup_v1",
          "tables": {
            "cash_entries": [
              {
                "id": "tx_rescued",
                "title": "Giao dịch đã cứu",
                "amount": 99000,
                "type": "income",
                "category": "salary",
                "occurred_at": "2026-04-20T10:00:00.000",
                "photo_paths": "[]",
                "wallet_name": "Ví tiền mặt",
                "tags": "[]",
                "source": "manual",
                "is_pending": 0
              }
            ]
          }
        }
        '''),
      );
      expect(count, 1);
    });

    test('downgrade from higher user_version preserves backup and opens cleanly', () async {
      final tempDir = await Directory.systemTemp.createTemp('cf_downgrade_');
      addTearDown(() => tempDir.delete(recursive: true));

      final dbPath = p.join(tempDir.path, 'cashflow.db');

      // Simulate a future v99 database on disk.
      final futureDb = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 99,
          onCreate: (db, version) async {
            await db.execute('CREATE TABLE sample (id TEXT PRIMARY KEY)');
          },
        ),
      );
      await futureDb.close();

      final currentDb = AppDatabase(factory: databaseFactoryFfi, dbPath: dbPath);
      addTearDown(currentDb.close);

      final opened = await currentDb.database;
      expect(opened.isOpen, isTrue);
      expect(currentDb.openIssueNotifier.value, isNull);
      expect(await File('$dbPath.bak.v99').exists(), isTrue);
    });
  });
}
