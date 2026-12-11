import 'package:flutter/foundation.dart';

/// Immutable domain entity for a reusable transaction tag.
@immutable
class TagItem {
  const TagItem({
    required this.id,
    required this.name,
    required this.iconKey,
  });

  final String id;
  final String name;
  final String iconKey;

  TagItem copyWith({
    String? id,
    String? name,
    String? iconKey,
  }) {
    return TagItem(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
    );
  }
}
