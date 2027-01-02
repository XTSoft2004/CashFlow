import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// CashFlow "Tranh khắc gỗ" palette: indigo carving ink, pagoda-flower gold,
/// vermilion and leaf green printed flat on rice paper.
abstract final class AppColors {
  // Woodblock inks (match the Ốc mascot artwork exactly)
  static const Color ink = Color(0xFF1E2357);
  static const Color inkSoft = Color(0xFF2F3575);
  static const Color gold = Color(0xFFF2A71B);
  static const Color goldSoft = Color(0xFFFFE2A0);
  static const Color vermilion = Color(0xFFE4472F);
  static const Color leaf = Color(0xFF1F8A5B);
  static const Color cream = Color(0xFFFFF1D6);

  // Brand & primary accent
  static const Color seed = ink;
  static const Color seedDark = gold;
  static const Color secondary = gold;

  // Semantic status. Base tones are darkened for text on paper (>= 4.5:1);
  // the *Dark tones are for text on the indigo hero.
  static const Color income = Color(0xFF18764D);
  static const Color incomeDark = Color(0xFF7ADBA9);
  static const Color expense = Color(0xFFC6351F);
  static const Color expenseDark = Color(0xFFFFA08E);
  static const Color warning = Color(0xFF9A5B00);
  static const Color warningDark = Color(0xFFFFC65C);

  // Rice-paper surfaces
  static const Color lightCanvas = Color(0xFFFBF5E6);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightSoftSurface = Color(0xFFFFF3DB);
  static const Color lightCardBorder = Color(0xFFE6D6B0);
  static const Color lightInkPrimary = ink;
  static const Color lightInkSecondary = Color(0xFF555A80);
  static const Color lightInkMuted = Color(0xFF6B7092);

  // Retained aliases for single-theme compatibility
  static const Color darkCanvas = lightCanvas;
  static const Color darkCard = lightCard;
  static const Color darkSoftSurface = lightSoftSurface;
  static const Color darkCardBorder = lightCardBorder;
  static const Color darkInkPrimary = lightInkPrimary;
  static const Color darkInkSecondary = lightInkSecondary;
  static const Color darkInkMuted = lightInkMuted;

  // Indigo hero & chart tokens
  static const Color heroSurface = ink;
  static const Color heroSurfaceEnd = inkSoft;
  static const Color heroOnSurface = Color(0xFFFFF8EA);
  static const Color heroMuted = Color(0xFFF6D48B);
  static const Color heroBarNormal = goldSoft;
  static const Color heroBarToday = gold;
  static const Color heroBarAlert = vermilion;

  /// Calendar heat-map steps, from a day with income only to heavy spending.
  static const Color heatIncome = Color(0xFFD5EFDF);
  static const Color heatLow = Color(0xFFFFF0CC);
  static const Color heatMedium = Color(0xFFFFDC97);
  static const Color heatHigh = Color(0xFFFFCBBD);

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
      'food' => gold,
      'housing' => const Color(0xFF16807A),
      'transport' => const Color(0xFF4A66D1),
      'shopping' => vermilion,
      'salary' => leaf,
      'other' => const Color(0xFF8A78C2),
      _ => inkSoft,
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
      'vietcombank' => leaf,
      'techcombank' => vermilion,
      'mb bank' => const Color(0xFF2563EB),
      'momo' => const Color(0xFFDB2777),
      _ => gold,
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
    primary: ink,
    onPrimary: heroOnSurface,
    primaryContainer: cream,
    onPrimaryContainer: ink,
    secondary: gold,
    onSecondary: ink,
    secondaryContainer: goldSoft,
    onSecondaryContainer: ink,
    surface: lightCard,
    onSurface: lightInkPrimary,
    onSurfaceVariant: lightInkSecondary,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: lightCard,
    surfaceContainerLow: lightCard,
    surfaceContainer: lightCanvas,
    surfaceContainerHigh: lightCard,
    surfaceContainerHighest: lightSoftSurface,
    outline: lightCardBorder,
    outlineVariant: lightCardBorder,
    inverseSurface: ink,
    onInverseSurface: heroOnSurface,
    error: expense,
  );

  static final ColorScheme darkScheme = lightScheme;
}
