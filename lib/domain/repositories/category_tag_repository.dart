import 'package:flutter/foundation.dart';
import 'package:cash_flow/core/result/result.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/models/tag_item.dart';
import 'package:cash_flow/domain/models/wallet_item.dart';

/// Repository contract for managing custom Categories, Tags, and Wallets/Banks.
abstract interface class CategoryTagRepository implements Listenable {
  List<CategoryItem> get currentCategories;
  List<TagItem> get currentTags;
  List<WalletItem> get currentWallets;

  Future<Result<List<CategoryItem>, Exception>> fetchCategories();
  Future<Result<void, Exception>> addCategory(CategoryItem item);
  Future<Result<void, Exception>> updateCategory(CategoryItem item);
  Future<Result<void, Exception>> deleteCategory(String id);

  Future<Result<List<TagItem>, Exception>> fetchTags();
  Future<Result<void, Exception>> addTag(TagItem item);
  Future<Result<void, Exception>> updateTag(TagItem item);
  Future<Result<void, Exception>> deleteTag(String id);

  Future<Result<List<WalletItem>, Exception>> fetchWallets();
  Future<Result<void, Exception>> addWallet(WalletItem item);
  Future<Result<void, Exception>> updateWallet(WalletItem item);
  Future<Result<void, Exception>> deleteWallet(String id);
}
