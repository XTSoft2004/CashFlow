import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';

class DatabaseOpenIssue {
  const DatabaseOpenIssue({
    required this.message,
    required this.error,
    this.backupSnapshotPath,
  });

  final String message;
  final Object error;
  final String? backupSnapshotPath;
}

/// Centralized SQLite database manager for CashFlow.
/// Supports injecting a custom [DatabaseFactory] and [dbPath] for FFI unit tests.
class AppDatabase {
  AppDatabase({
    this._factory,
    String? dbPath,
    this._onUpgradeOverride,
  }) : _customPath = dbPath;

  static final AppDatabase instance = AppDatabase();

  static const _dbName = 'cashflow.db';
  static const _dbVersion = 6;
  static const int currentSchemaVersion = _dbVersion;

  final DatabaseFactory? _factory;
  final String? _customPath;
  final Future<void> Function(Database db, int oldVersion, int newVersion)?
      _onUpgradeOverride;
  Database? _db;
  Future<Database>? _openingFuture;
  int _ledgerRevision = 0;

  final ValueNotifier<DatabaseOpenIssue?> openIssueNotifier =
      ValueNotifier<DatabaseOpenIssue?>(null);

  int get ledgerRevision => _ledgerRevision;

  void notifyLedgerWrite() => _ledgerRevision++;

  void clearOpenError() {
    openIssueNotifier.value = null;
  }

  Future<String> getDatabasePath() async {
    return _customPath ?? p.join(await getDatabasesPath(), _dbName);
  }

  Future<void> checkpointWal() async {
    final db = _db;
    if (db == null || !db.isOpen) return;
    try {
      await db.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    } catch (_) {}
  }

  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    return _openingFuture ??= _open();
  }

  Future<Database> _open() async {
    final path = _customPath ?? p.join(await getDatabasesPath(), _dbName);
    try {
      final factory = _factory ?? databaseFactory;
      _db = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: _dbVersion,
          onConfigure: (db) async {
            await db.rawQuery('PRAGMA busy_timeout = 5000');
            try {
              await db.rawQuery('PRAGMA journal_mode = WAL');
            } catch (_) {}
          },
          onCreate: _onCreate,
          onUpgrade: _onUpgradeOverride ?? _onUpgrade,
          onDowngrade: _onDowngrade,
        ),
      );
      openIssueNotifier.value = null;
      return _db!;
    } catch (e) {
      final backupPath = await _findLatestUpgradeBackup(path);
      openIssueNotifier.value = DatabaseOpenIssue(
        message:
            'Không thể mở hoặc nâng cấp dữ liệu ứng dụng. Dữ liệu gốc của bạn vẫn được giữ nguyên để khôi phục.',
        error: e,
        backupSnapshotPath: backupPath,
      );
      rethrow;
    } finally {
      _openingFuture = null;
    }
  }

  Future<String?> _findLatestUpgradeBackup(String dbPath) async {
    if (dbPath == ':memory:') return null;
    try {
      final dir = Directory(p.dirname(dbPath));
      if (!await dir.exists()) return null;
      final baseName = p.basename(dbPath);
      final candidates = <File>[];
      await for (final entity in dir.list()) {
        if (entity is File && p.basename(entity.path).startsWith('$baseName.bak.')) {
          candidates.add(entity);
        }
      }
      if (candidates.isEmpty) return null;
      candidates.sort((a, b) => b.path.compareTo(a.path));
      return candidates.first.path;
    } catch (_) {
      return null;
    }
  }

  Future<void> _onDowngrade(Database db, int oldVersion, int newVersion) async {
    try {
      final path = db.path;
      if (path.isNotEmpty && path != ':memory:') {
        final source = File(path);
        if (await source.exists()) {
          await source.copy('$path.bak.v$oldVersion');
        }
      }
    } catch (_) {}
  }

  /// Preserves any existing database file as a `.rescue` snapshot and
  /// re-creates a clean database ready for JSON backup restoration.
  Future<void> resetDatabaseForRecovery() async {
    await close();
    final path = await getDatabasePath();
    if (path != ':memory:') {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      for (final suffix in const ['', '-wal', '-shm']) {
        final file = File('$path$suffix');
        if (await file.exists()) {
          if (suffix.isEmpty) {
            await file.rename('$path.rescue.$stamp');
          } else {
            await file.delete();
          }
        }
      }
    }
    openIssueNotifier.value = null;
    await database;
    notifyLedgerWrite();
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    try {
      final path = db.path;
      if (path.isNotEmpty && path != ':memory:') {
        final source = File(path);
        if (await source.exists()) {
          await source.copy('$path.bak.v$oldVersion');
        }
      }
    } catch (_) {}
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE cash_entries ADD COLUMN is_pending INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 3) await _createAutoImportSchema(db);
    if (oldVersion < 6) await _addMoneyMoves(db);
  }

  /// Two lines of the app each had their own version 4, one adding
  /// `to_wallet_name`, the other `wallet_transfers` (then debts in 5). This
  /// brings either to the same schema, so it looks before it adds.
  Future<void> _addMoneyMoves(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info(cash_entries)');
    if (!columns.any((c) => c['name'] == 'to_wallet_name')) {
      await db.execute(
        'ALTER TABLE cash_entries ADD COLUMN to_wallet_name TEXT',
      );
    }
    await _createTransferSchema(db);
    await _createDebtSchema(db);
  }

  Future<void> _createDebtSchema(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS debts (
        id TEXT PRIMARY KEY,
        person TEXT NOT NULL,
        direction TEXT NOT NULL,
        amount INTEGER NOT NULL,
        started_at TEXT NOT NULL,
        due_date TEXT,
        wallet_name TEXT,
        note TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS debt_payments (
        id TEXT PRIMARY KEY,
        debt_id TEXT NOT NULL,
        amount INTEGER NOT NULL,
        paid_at TEXT NOT NULL,
        wallet_name TEXT
      )
    ''');
  }

  Future<void> _createTransferSchema(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS wallet_transfers (
      id TEXT PRIMARY KEY,
      from_wallet TEXT NOT NULL,
      to_wallet TEXT NOT NULL,
      amount INTEGER NOT NULL,
      occurred_at TEXT NOT NULL,
      note TEXT
    )
  ''');

  Future<void> _createAutoImportSchema(Database db) async {
    await db.execute('''
      CREATE TABLE bank_import_events (
        event_key TEXT PRIMARY KEY,
        entry_id TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX idx_cash_entries_wallet_time
      ON cash_entries(wallet_name COLLATE NOCASE, occurred_at DESC)
    ''');
  }

  Future<void> _onCreate(Database db, int version) async {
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
        to_wallet_name TEXT,
        tags TEXT NOT NULL,
        source TEXT NOT NULL,
        is_pending INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_cash_entries_occurred_at ON cash_entries(occurred_at DESC)',
    );

    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        category TEXT,
        limit_amount INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE categories (
        id TEXT PRIMARY KEY,
        cat_key TEXT NOT NULL,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE tags (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE wallets (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    await _createAutoImportSchema(db);
    await _createTransferSchema(db);
    await _createDebtSchema(db);

    // Seed default categories, tags, wallets, and budgets on first creation.
    final batch = db.batch();
    for (final cat in InMemoryCategoryTagRepository.defaultCategories) {
      batch.insert('categories', {
        'id': cat.id,
        'cat_key': cat.key,
        'name': cat.name,
        'icon_key': cat.iconKey,
        'color_value': cat.colorValue,
      });
    }
    for (final tag in InMemoryCategoryTagRepository.defaultTags) {
      batch.insert('tags', {
        'id': tag.id,
        'name': tag.name,
        'icon_key': tag.iconKey,
      });
    }
    for (final wallet in InMemoryCategoryTagRepository.defaultWallets) {
      batch.insert('wallets', {
        'id': wallet.id,
        'name': wallet.name,
        'icon_key': wallet.iconKey,
        'color_value': wallet.colorValue,
      });
    }
    batch.insert('budgets', {
      'id': 'budget-monthly',
      'category': null,
      'limit_amount': 10000000,
    });
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      await existing.close();
      _db = null;
      notifyLedgerWrite();
    }
  }
}
