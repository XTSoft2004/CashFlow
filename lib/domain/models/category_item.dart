import 'package:flutter/foundation.dart';

/// Immutable domain entity for a transaction category.
@immutable
class CategoryItem {
  const CategoryItem({
    required this.id,
    required this.key,
    required this.name,
    required this.iconKey,
    required this.colorValue,
  });

  final String id;
  final String key;
  final String name;
  final String iconKey;
  final int colorValue;

  CategoryItem copyWith({
    String? id,
    String? key,
    String? name,
    String? iconKey,
    int? colorValue,
  }) {
    return CategoryItem(
      id: id ?? this.id,
      key: key ?? this.key,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}
