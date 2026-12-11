import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/models/tag_item.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';

/// In-memory repository for custom Categories, Tags, and Wallets/Banks.
class InMemoryCategoryTagRepository extends ChangeNotifier
    implements CategoryTagRepository {
  InMemoryCategoryTagRepository({
    List<CategoryItem>? initialCategories,
    List<TagItem>? initialTags,
    List<WalletItem>? initialWallets,
  }) : _categories = List<CategoryItem>.from(
         initialCategories ?? defaultCategories,
       ),
       _tags = List<TagItem>.from(initialTags ?? defaultTags),
       _wallets = List<WalletItem>.from(initialWallets ?? defaultWallets);

  static const List<CategoryItem> defaultCategories = [
    CategoryItem(
      id: 'cat-food',
      key: 'Food',
      name: 'Ăn uống',
      iconKey: 'utensils',
      colorValue: 0xFFD97706,
    ),
    CategoryItem(
      id: 'cat-housing',
      key: 'Housing',
      name: 'Nhà cửa',
      iconKey: 'house',
      colorValue: 0xFF0D9488,
    ),
    CategoryItem(
      id: 'cat-transport',
      key: 'Transport',
      name: 'Di chuyển',
      iconKey: 'car',
      colorValue: 0xFF0284C7,
    ),
    CategoryItem(
      id: 'cat-shopping',
      key: 'Shopping',
      name: 'Mua sắm',
      iconKey: 'shoppingBag',
      colorValue: 0xFFDB2777,
    ),
    CategoryItem(
      id: 'cat-salary',
      key: 'Salary',
      name: 'Thu nhập',
      iconKey: 'banknote',
      colorValue: 0xFF059669,
    ),
    CategoryItem(
      id: 'cat-other',
      key: 'Other',
      name: 'Khác',
      iconKey: 'sparkles',
      colorValue: 0xFF64748B,
    ),
  ];

  static const List<TagItem> defaultTags = [
    TagItem(id: 'tag-lunch', name: 'ăn trưa', iconKey: 'coffee'),
    TagItem(id: 'tag-work', name: 'công việc', iconKey: 'briefcase'),
    TagItem(id: 'tag-market', name: 'siêu thị', iconKey: 'shoppingCart'),
    TagItem(id: 'tag-fixed', name: 'cố định', iconKey: 'bookmark'),
    TagItem(id: 'tag-fun', name: 'giải trí', iconKey: 'gamepad2'),
    TagItem(id: 'tag-health', name: 'sức khỏe', iconKey: 'heart'),
  ];

  static const List<WalletItem> defaultWallets = [
    WalletItem(
      id: 'wallet-cash',
      name: 'Tiền mặt',
      iconKey: 'banknote',
      colorValue: 0xFF0D9488,
    ),
    WalletItem(
      id: 'wallet-vcb',
      name: 'Vietcombank',
      iconKey: 'creditCard',
      colorValue: 0xFF059669,
    ),
    WalletItem(
      id: 'wallet-tcb',
      name: 'Techcombank',
      iconKey: 'creditCard',
      colorValue: 0xFFDC2626,
    ),
    WalletItem(
      id: 'wallet-mb',
      name: 'MB Bank',
      iconKey: 'creditCard',
      colorValue: 0xFF0284C7,
    ),
    WalletItem(
      id: 'wallet-momo',
      name: 'MoMo',
      iconKey: 'smartphone',
      colorValue: 0xFFDB2777,
    ),
  ];

  final List<CategoryItem> _categories;
  final List<TagItem> _tags;
  final List<WalletItem> _wallets;

  @override
  List<CategoryItem> get currentCategories => List.unmodifiable(_categories);

  @override
  List<TagItem> get currentTags => List.unmodifiable(_tags);

  @override
  List<WalletItem> get currentWallets => List.unmodifiable(_wallets);

  @override
  Future<Result<List<CategoryItem>, Exception>> fetchCategories() async =>
      Ok(currentCategories);

  @override
  Future<Result<void, Exception>> addCategory(CategoryItem item) async {
    _categories.add(item);
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> updateCategory(CategoryItem item) async {
    final idx = _categories.indexWhere((c) => c.id == item.id);
    if (idx >= 0) {
      _categories[idx] = item;
      notifyListeners();
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> deleteCategory(String id) async {
    _categories.removeWhere((c) => c.id == id);
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<List<TagItem>, Exception>> fetchTags() async => Ok(currentTags);

  @override
  Future<Result<void, Exception>> addTag(TagItem item) async {
    _tags.add(item);
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> updateTag(TagItem item) async {
    final idx = _tags.indexWhere((t) => t.id == item.id);
    if (idx >= 0) {
      _tags[idx] = item;
      notifyListeners();
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> deleteTag(String id) async {
    _tags.removeWhere((t) => t.id == id);
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<List<WalletItem>, Exception>> fetchWallets() async =>
      Ok(currentWallets);

  @override
  Future<Result<void, Exception>> addWallet(WalletItem item) async {
    _wallets.add(item);
    notifyListeners();
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> updateWallet(WalletItem item) async {
    final idx = _wallets.indexWhere((w) => w.id == item.id);
    if (idx >= 0) {
      _wallets[idx] = item;
      notifyListeners();
    }
    return const Ok(null);
  }

  @override
  Future<Result<void, Exception>> deleteWallet(String id) async {
    _wallets.removeWhere((w) => w.id == id);
    notifyListeners();
    return const Ok(null);
  }
}
