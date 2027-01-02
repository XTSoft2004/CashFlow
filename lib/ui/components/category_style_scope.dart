import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_icon_catalog.dart';
import 'package:cash_flow/data/repositories/in_memory_category_tag_repository.dart';
import 'package:cash_flow/domain/models/category_item.dart';
import 'package:cash_flow/domain/repositories/category_tag_repository.dart';

/// Makes the colour and icon the user picked for a category available to every
/// route. Sits above the navigator so sheets and dialogs see it too.
class CategoryStyleScope extends InheritedNotifier<CategoryTagRepository> {
  const CategoryStyleScope({
    super.key,
    required CategoryTagRepository repository,
    required super.child,
  }) : super(notifier: repository);

  static CategoryItem? _itemOf(BuildContext context, String category) {
    final repository = context
        .dependOnInheritedWidgetOfExactType<CategoryStyleScope>()
        ?.notifier;
    if (repository == null) return null;
    final key = category.toLowerCase();
    for (final item in repository.currentCategories) {
      if (item.key.toLowerCase() == key) return item;
    }
    return null;
  }

  /// Built-in categories keep the brand colour until the user picks another.
  static bool _isStockColor(CategoryItem item) =>
      InMemoryCategoryTagRepository.defaultCategories.any(
        (stock) => stock.key == item.key && stock.colorValue == item.colorValue,
      );
}

extension CategoryStyle on BuildContext {
  Color categoryColor(String category) {
    final item = CategoryStyleScope._itemOf(this, category);
    return item == null || CategoryStyleScope._isStockColor(item)
        ? AppColors.categoryColor(category)
        : Color(item.colorValue);
  }

  String? categoryIconKey(String category) =>
      CategoryStyleScope._itemOf(this, category)?.iconKey;

  IconData categoryIcon(String category) {
    final key = categoryIconKey(category);
    return key == null
        ? AppColors.categoryIcon(category)
        : AppIconCatalog.iconFor(key);
  }
}
