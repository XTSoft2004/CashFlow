import 'package:flutter/material.dart';

/// Emerald & Warm Slate semantic color tokens (WCAG AA >= 4.5:1 contrast).
abstract final class AppColors {
  static const Color seed = Color(0xFF059669);
  static const Color secondary = Color(0xFF0D9488);

  // Semantic status
  static const Color income = Color(0xFF059669);
  static const Color incomeDark = Color(0xFF34D399);
  static const Color expense = Color(0xFFDC2626);
  static const Color expenseDark = Color(0xFFF87171);
  static const Color warning = Color(0xFFD97706);
  static const Color warningDark = Color(0xFFFBBF24);

  // Light canvas & card surfaces
  static const Color lightCanvas = Color(0xFFF6F8F7);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSoftSurface = Color(0xFFEDF2F0);
  static const Color lightCardBorder = Color(0xFFE2E8E5);

  // Dark canvas & card surfaces
  static const Color darkCanvas = Color(0xFF0B1210);
  static const Color darkCard = Color(0xFF131D1A);
  static const Color darkSoftSurface = Color(0xFF1B2925);
  static const Color darkCardBorder = Color(0xFF243630);

  // Deep Emerald Obsidian Hero Card tokens
  static const Color heroSurface = Color(0xFF0B3B34);
  static const Color heroSurfaceEnd = Color(0xFF0D2B27);
  static const Color heroOnSurface = Color(0xFFF8FAFC);
  static const Color heroMuted = Color(0xFFA7C4BD);
  static const Color heroBarNormal = Color(0xFF1E4D45);
  static const Color heroBarToday = Color(0xFF34D399);
  static const Color heroBarAlert = Color(0xFFFB7185);

  static Color incomeFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? incomeDark : income;

  static Color expenseFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? expenseDark : expense;

  static Color warningFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? warningDark : warning;

  static Color categoryColor(String category) {
    return switch (category.toLowerCase()) {
      'food' => const Color(0xFFD97706),
      'housing' => const Color(0xFF0D9488),
      'transport' => const Color(0xFF0284C7),
      'shopping' => const Color(0xFFDB2777),
      'salary' => income,
      _ => const Color(0xFF64748B),
    };
  }

  static String categoryLabel(String category) {
    return switch (category.toLowerCase()) {
      'food' => 'Ăn uống',
      'housing' => 'Nhà cửa',
      'transport' => 'Di chuyển',
      'shopping' => 'Mua sắm',
      'salary' => 'Thu nhập',
      'other' => 'Khác',
      _ => category,
    };
  }

  static IconData categoryIcon(String category) {
    return switch (category.toLowerCase()) {
      'food' => Icons.restaurant_rounded,
      'housing' => Icons.home_rounded,
      'transport' => Icons.directions_car_rounded,
      'shopping' => Icons.shopping_bag_rounded,
      'salary' => Icons.payments_rounded,
      _ => Icons.category_rounded,
    };
  }

  static Color walletColor(String wallet) {
    return switch (wallet.toLowerCase()) {
      'vietcombank' => const Color(0xFF059669),
      'techcombank' => const Color(0xFFDC2626),
      'mb bank' => const Color(0xFF2563EB),
      'momo' => const Color(0xFFDB2777),
      _ => const Color(0xFF0D9488),
    };
  }

  static IconData walletIcon(String wallet) {
    return switch (wallet.toLowerCase()) {
      'tiền mặt' => Icons.payments_outlined,
      'momo' => Icons.smartphone_rounded,
      _ => Icons.account_balance_rounded,
    };
  }

  static final ColorScheme lightScheme = ColorScheme.fromSeed(
    seedColor: seed,
    secondary: secondary,
    brightness: Brightness.light,
    surface: lightCanvas,
    surfaceContainerLowest: lightCard,
    surfaceContainerLow: lightCard,
    surfaceContainer: lightSoftSurface,
  );

  static final ColorScheme darkScheme = ColorScheme.fromSeed(
    seedColor: seed,
    secondary: secondary,
    brightness: Brightness.dark,
    surface: darkCanvas,
    surfaceContainerLowest: darkCard,
    surfaceContainerLow: darkCard,
    surfaceContainer: darkSoftSurface,
  );
}
