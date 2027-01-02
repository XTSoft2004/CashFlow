import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';

/// Centralized SQLite database manager for CashFlow.
/// Supports injecting a custom [DatabaseFactory] and [dbPath] for FFI unit tests.
class AppDatabase {
  AppDatabase({this._factory, String? dbPath}) : _customPath = dbPath;

  static final AppDatabase instance = AppDatabase();

  static const _dbName = 'cashflow.db';
  static const _dbVersion = 5;

  final DatabaseFactory? _factory;
  final String? _customPath;
  Database? _db;
  Future<Database>? _openingFuture;
  int _ledgerRevision = 0;

  int get ledgerRevision => _ledgerRevision;

  void notifyLedgerWrite() => _ledgerRevision++;

  Future<Database> get database async {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    return _openingFuture ??= _open();
  }

  Future<Database> _open() async {
    try {
      final factory = _factory ?? databaseFactory;
      final path = _customPath ?? p.join(await getDatabasesPath(), _dbName);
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
          onUpgrade: _onUpgrade,
        ),
      );
      return _db!;
    } finally {
      _openingFuture = null;
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE cash_entries ADD COLUMN is_pending INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (oldVersion < 3) await _createAutoImportSchema(db);
    if (oldVersion < 4) await _createTransferSchema(db);
    if (oldVersion < 5) await _createDebtSchema(db);
  }

  Future<void> _createDebtSchema(Database db) async {
    await db.execute('''
      CREATE TABLE debts (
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
      CREATE TABLE debt_payments (
        id TEXT PRIMARY KEY,
        debt_id TEXT NOT NULL,
        amount INTEGER NOT NULL,
        paid_at TEXT NOT NULL,
        wallet_name TEXT
      )
    ''');
  }

  Future<void> _createTransferSchema(Database db) => db.execute('''
    CREATE TABLE wallet_transfers (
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
