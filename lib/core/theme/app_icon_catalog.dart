import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

@immutable
class AppIconEntry {
  const AppIconEntry({required this.key, required this.icon});

  final String key;
  final IconData icon;
}

/// Curated catalog of 50 Lucide icons for custom Categories and Tags.
abstract final class AppIconCatalog {
  static const List<AppIconEntry> entries = [
    AppIconEntry(key: 'utensils', icon: LucideIcons.utensils),
    AppIconEntry(key: 'coffee', icon: LucideIcons.coffee),
    AppIconEntry(key: 'pizza', icon: LucideIcons.pizza),
    AppIconEntry(key: 'cake', icon: LucideIcons.cake),
    AppIconEntry(key: 'beer', icon: LucideIcons.beer),
    AppIconEntry(key: 'house', icon: LucideIcons.house),
    AppIconEntry(key: 'zap', icon: LucideIcons.zap),
    AppIconEntry(key: 'droplets', icon: LucideIcons.droplets),
    AppIconEntry(key: 'wifi', icon: LucideIcons.wifi),
    AppIconEntry(key: 'wrench', icon: LucideIcons.wrench),
    AppIconEntry(key: 'car', icon: LucideIcons.car),
    AppIconEntry(key: 'bus', icon: LucideIcons.bus),
    AppIconEntry(key: 'trainFront', icon: LucideIcons.trainFront),
    AppIconEntry(key: 'bike', icon: LucideIcons.bike),
    AppIconEntry(key: 'fuel', icon: LucideIcons.fuel),
    AppIconEntry(key: 'plane', icon: LucideIcons.plane),
    AppIconEntry(key: 'shoppingBag', icon: LucideIcons.shoppingBag),
    AppIconEntry(key: 'shoppingCart', icon: LucideIcons.shoppingCart),
    AppIconEntry(key: 'shirt', icon: LucideIcons.shirt),
    AppIconEntry(key: 'gift', icon: LucideIcons.gift),
    AppIconEntry(key: 'smartphone', icon: LucideIcons.smartphone),
    AppIconEntry(key: 'tv', icon: LucideIcons.tv),
    AppIconEntry(key: 'camera', icon: LucideIcons.camera),
    AppIconEntry(key: 'film', icon: LucideIcons.film),
    AppIconEntry(key: 'music', icon: LucideIcons.music),
    AppIconEntry(key: 'gamepad2', icon: LucideIcons.gamepad2),
    AppIconEntry(key: 'banknote', icon: LucideIcons.banknote),
    AppIconEntry(key: 'coins', icon: LucideIcons.coins),
    AppIconEntry(key: 'wallet', icon: LucideIcons.wallet),
    AppIconEntry(key: 'creditCard', icon: LucideIcons.creditCard),
    AppIconEntry(key: 'piggyBank', icon: LucideIcons.piggyBank),
    AppIconEntry(key: 'trendingUp', icon: LucideIcons.trendingUp),
    AppIconEntry(key: 'receipt', icon: LucideIcons.receipt),
    AppIconEntry(key: 'briefcase', icon: LucideIcons.briefcase),
    AppIconEntry(key: 'graduationCap', icon: LucideIcons.graduationCap),
    AppIconEntry(key: 'bookOpen', icon: LucideIcons.bookOpen),
    AppIconEntry(key: 'heart', icon: LucideIcons.heart),
    AppIconEntry(key: 'stethoscope', icon: LucideIcons.stethoscope),
    AppIconEntry(key: 'pill', icon: LucideIcons.pill),
    AppIconEntry(key: 'dumbbell', icon: LucideIcons.dumbbell),
    AppIconEntry(key: 'baby', icon: LucideIcons.baby),
    AppIconEntry(key: 'dog', icon: LucideIcons.dog),
    AppIconEntry(key: 'scissors', icon: LucideIcons.scissors),
    AppIconEntry(key: 'sparkles', icon: LucideIcons.sparkles),
    AppIconEntry(key: 'umbrella', icon: LucideIcons.umbrella),
    AppIconEntry(key: 'sun', icon: LucideIcons.sun),
    AppIconEntry(key: 'flame', icon: LucideIcons.flame),
    AppIconEntry(key: 'star', icon: LucideIcons.star),
    AppIconEntry(key: 'bookmark', icon: LucideIcons.bookmark),
    AppIconEntry(key: 'tag', icon: LucideIcons.tag),
  ];

  static final Map<String, IconData> _byKey = {
    for (final entry in entries) entry.key: entry.icon,
  };

  static IconData iconFor(String key) => _byKey[key] ?? LucideIcons.tag;

  static String? assetFor(String key) =>
      _byKey.containsKey(key) ? 'assets/icons/$key.png' : null;

  static const List<int> paletteColorValues = [
    0xFFD97706, // Amber
    0xFF0D9488, // Teal
    0xFF0284C7, // Sky
    0xFFDB2777, // Rose
    0xFF059669, // Emerald
    0xFF7C3AED, // Violet
    0xFFDC2626, // Red
    0xFF64748B, // Slate
  ];
}
