import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/data/database/app_database.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/models/tag_item.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';

class SqliteCategoryTagRepository extends ChangeNotifier
    implements CategoryTagRepository {
  SqliteCategoryTagRepository({required this._database});

  final AppDatabase _database;

  List<CategoryItem> _categories =
      List.of(InMemoryCategoryTagRepository.defaultCategories);
  List<TagItem> _tags = List.of(InMemoryCategoryTagRepository.defaultTags);
  List<WalletItem> _wallets =
      List.of(InMemoryCategoryTagRepository.defaultWallets);

  @override
  List<CategoryItem> get currentCategories => List.unmodifiable(_categories);

  @override
  List<TagItem> get currentTags => List.unmodifiable(_tags);

  @override
  List<WalletItem> get currentWallets => List.unmodifiable(_wallets);

  @override
  Future<Result<List<CategoryItem>, Exception>> fetchCategories() async {
    try {
      final db = await _database.database;
      final rows = await db.query('categories');
      _categories = rows
          .map(
            (Map<String, Object?> r) => CategoryItem(
              id: r['id']! as String,
              key: r['cat_key']! as String,
              name: r['name']! as String,
              iconKey: r['icon_key']! as String,
              colorValue: r['color_value']! as int,
            ),
          )
          .toList();
      notifyListeners();
      return Ok(currentCategories);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> addCategory(CategoryItem item) async {
    try {
      final db = await _database.database;
      await db.insert(
        'categories',
        {
          'id': item.id,
          'cat_key': item.key,
          'name': item.name,
          'icon_key': item.iconKey,
          'color_value': item.colorValue,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _categories = [..._categories, item];
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> updateCategory(CategoryItem item) async {
    try {
      final db = await _database.database;
      await db.update(
        'categories',
        {
          'cat_key': item.key,
          'name': item.name,
          'icon_key': item.iconKey,
          'color_value': item.colorValue,
        },
        where: 'id = ?',
        whereArgs: [item.id],
      );
      final idx = _categories.indexWhere((c) => c.id == item.id);
      if (idx >= 0) {
        _categories[idx] = item;
        notifyListeners();
      }
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteCategory(String id) async {
    try {
      final db = await _database.database;
      await db.delete('categories', where: 'id = ?', whereArgs: [id]);
      _categories.removeWhere((c) => c.id == id);
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<List<TagItem>, Exception>> fetchTags() async {
    try {
      final db = await _database.database;
      final rows = await db.query('tags');
      _tags = rows
          .map(
            (Map<String, Object?> r) => TagItem(
              id: r['id']! as String,
              name: r['name']! as String,
              iconKey: r['icon_key']! as String,
            ),
          )
          .toList();
      notifyListeners();
      return Ok(currentTags);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> addTag(TagItem item) async {
    try {
      final db = await _database.database;
      await db.insert(
        'tags',
        {'id': item.id, 'name': item.name, 'icon_key': item.iconKey},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _tags = [..._tags, item];
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> updateTag(TagItem item) async {
    try {
      final db = await _database.database;
      await db.update(
        'tags',
        {'name': item.name, 'icon_key': item.iconKey},
        where: 'id = ?',
        whereArgs: [item.id],
      );
      final idx = _tags.indexWhere((t) => t.id == item.id);
      if (idx >= 0) {
        _tags[idx] = item;
        notifyListeners();
      }
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteTag(String id) async {
    try {
      final db = await _database.database;
      await db.delete('tags', where: 'id = ?', whereArgs: [id]);
      _tags.removeWhere((t) => t.id == id);
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<List<WalletItem>, Exception>> fetchWallets() async {
    try {
      final db = await _database.database;
      final rows = await db.query('wallets');
      _wallets = rows
          .map(
            (Map<String, Object?> r) => WalletItem(
              id: r['id']! as String,
              name: r['name']! as String,
              iconKey: r['icon_key']! as String,
              colorValue: r['color_value']! as int,
            ),
          )
          .toList();
      notifyListeners();
      return Ok(currentWallets);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> addWallet(WalletItem item) async {
    try {
      final db = await _database.database;
      await db.insert(
        'wallets',
        {
          'id': item.id,
          'name': item.name,
          'icon_key': item.iconKey,
          'color_value': item.colorValue,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      _wallets = [..._wallets, item];
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> updateWallet(WalletItem item) async {
    try {
      final db = await _database.database;
      await db.update(
        'wallets',
        {
          'name': item.name,
          'icon_key': item.iconKey,
          'color_value': item.colorValue,
        },
        where: 'id = ?',
        whereArgs: [item.id],
      );
      final idx = _wallets.indexWhere((w) => w.id == item.id);
      if (idx >= 0) {
        _wallets[idx] = item;
        notifyListeners();
      }
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }

  @override
  Future<Result<void, Exception>> deleteWallet(String id) async {
    try {
      final db = await _database.database;
      await db.delete('wallets', where: 'id = ?', whereArgs: [id]);
      _wallets.removeWhere((w) => w.id == id);
      notifyListeners();
      return const Ok(null);
    } on Exception catch (e) {
      return Err(e);
    }
  }
}
