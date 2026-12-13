import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// CashFlow Signature Palette ("Layered Sage & Deep Emerald"):
/// Distinct sage-mint canvas with crisp porcelain cards and deep emerald hero depth.
abstract final class AppColors {
  // Brand & Primary Accent (Vibrant Jade)
  static const Color seed = Color(0xFF0B8765);
  static const Color seedDark = Color(0xFF34D399);
  static const Color secondary = Color(0xFF0B8765);

  // Semantic status (fresh, modern high-contrast)
  static const Color income = Color(0xFF059669);
  static const Color incomeDark = Color(0xFF34D399);
  static const Color expense = Color(0xFFE11D48);
  static const Color expenseDark = Color(0xFFFB7185);
  static const Color warning = Color(0xFFD97706);
  static const Color warningDark = Color(0xFFFBBF24);

  // Layered Sage-Mint surfaces (clear depth between canvas and cards)
  static const Color lightCanvas = Color(0xFFE7EFEA);
  static const Color lightCard = Color(0xFFFAFCFB);
  static const Color lightSoftSurface = Color(0xFFDCE8E1);
  static const Color lightCardBorder = Color(0xFFC9DBD1);
  static const Color lightInkPrimary = Color(0xFF0F172A);
  static const Color lightInkSecondary = Color(0xFF475569);
  static const Color lightInkMuted = Color(0xFF64748B);

  // Retained aliases for single-theme compatibility
  static const Color darkCanvas = lightCanvas;
  static const Color darkCard = lightCard;
  static const Color darkSoftSurface = lightSoftSurface;
  static const Color darkCardBorder = lightCardBorder;
  static const Color darkInkPrimary = lightInkPrimary;
  static const Color darkInkSecondary = lightInkSecondary;
  static const Color darkInkMuted = lightInkMuted;

  // Signature Hero & Chart tokens (Deep Emerald)
  static const Color heroSurface = Color(0xFF0B3B31);
  static const Color heroSurfaceEnd = Color(0xFF0F4F41);
  static const Color heroOnSurface = Color(0xFFF8FAFC);
  static const Color heroMuted = Color(0xFFA7F3D0);
  static const Color heroBarNormal = Color(0xFFCFE0D7);
  static const Color heroBarToday = Color(0xFF0B8765);
  static const Color heroBarAlert = Color(0xFFE11D48);

  static Color incomeFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? incomeDark : income;

  static Color expenseFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? expenseDark : expense;

  static Color warningFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? warningDark : warning;

  static Color borderFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkCardBorder
          : lightCardBorder;

  static Color softSurfaceFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? darkSoftSurface
          : lightSoftSurface;

  static Color categoryColor(String category) {
    return switch (category.toLowerCase()) {
      'food' => const Color(0xFFF97316),
      'housing' => const Color(0xFF0B8765),
      'transport' => const Color(0xFF3B82F6),
      'shopping' => const Color(0xFFEC4899),
      'salary' => income,
      _ => seed,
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
      'food' => LucideIcons.utensils,
      'housing' => LucideIcons.house,
      'transport' => LucideIcons.car,
      'shopping' => LucideIcons.shoppingBag,
      'salary' => LucideIcons.banknote,
      _ => LucideIcons.tag,
    };
  }

  static Color walletColor(String wallet) {
    return switch (wallet.toLowerCase()) {
      'vietcombank' => const Color(0xFF0B8765),
      'techcombank' => const Color(0xFFE11D48),
      'mb bank' => const Color(0xFF2563EB),
      'momo' => const Color(0xFFDB2777),
      _ => const Color(0xFF475569),
    };
  }

  static IconData walletIcon(String wallet) {
    return switch (wallet.toLowerCase()) {
      'tiền mặt' => LucideIcons.banknote,
      'momo' => LucideIcons.smartphone,
      _ => LucideIcons.landmark,
    };
  }

  static final ColorScheme lightScheme = ColorScheme.fromSeed(
    seedColor: seed,
    secondary: secondary,
    brightness: Brightness.light,
  ).copyWith(
    primary: seed,
    onPrimary: const Color(0xFFFAFCFB),
    secondary: secondary,
    surface: lightCard,
    onSurface: lightInkPrimary,
    onSurfaceVariant: lightInkSecondary,
    outline: lightCardBorder,
    outlineVariant: lightCardBorder,
    surfaceContainerHighest: lightSoftSurface,
    error: expense,
  );

  static final ColorScheme darkScheme = lightScheme;
}
