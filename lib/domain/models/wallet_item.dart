import 'package:flutter/foundation.dart';

/// Immutable domain entity for a user-managed wallet or bank account.
@immutable
class WalletItem {
  const WalletItem({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.colorValue,
  });

  final String id;
  final String name;
  final String iconKey;
  final int colorValue;

  WalletItem copyWith({
    String? id,
    String? name,
    String? iconKey,
    int? colorValue,
  }) {
    return WalletItem(
      id: id ?? this.id,
      name: name ?? this.name,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}
