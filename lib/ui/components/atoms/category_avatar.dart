import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_icon_catalog.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

/// Displays the bundled woodblock icon for [iconKey] or built-in [category],
/// falling back to [AppIconCatalog.iconFor] / [AppColors.categoryIcon].
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({
    super.key,
    required this.category,
    this.iconKey,
    this.color,
    this.size = 38,
  });

  final String category;
  final String? iconKey;
  final Color? color;
  final double size;

  static String? assetFor(String category, {String? iconKey}) {
    if (iconKey != null) {
      final byIcon = AppIconCatalog.assetFor(iconKey);
      if (byIcon != null) return byIcon;
    }
    return switch (category.toLowerCase()) {
      'food' => 'assets/icons/utensils.png',
      'housing' => 'assets/icons/house.png',
      'transport' => 'assets/icons/car.png',
      'shopping' => 'assets/icons/shoppingBag.png',
      'salary' => 'assets/icons/banknote.png',
      'other' => 'assets/icons/sparkles.png',
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final iconKey = this.iconKey ?? context.categoryIconKey(category);
    final asset = assetFor(category, iconKey: iconKey);
    final catColor = color ?? context.categoryColor(category);
    final bgColor = AppColors.softSurfaceFor(context);
    final radius = BorderRadius.circular(
      size <= 28 ? AppRadius.sm : AppRadius.md,
    );
    final fallbackIcon = iconKey != null
        ? AppIconCatalog.iconFor(iconKey)
        : AppColors.categoryIcon(category);

    if (asset != null) {
      return Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.1),
        decoration: BoxDecoration(color: bgColor, borderRadius: radius),
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          cacheHeight:
              (size * MediaQuery.devicePixelRatioOf(context)).round().clamp(
                24,
                160,
              ),
          errorBuilder: (_, _, _) => Icon(
            fallbackIcon,
            color: catColor,
            size: size * 0.5,
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: catColor.withValues(alpha: 0.10),
        borderRadius: radius,
        border: Border.all(color: catColor.withValues(alpha: 0.22)),
      ),
      child: Icon(
        fallbackIcon,
        color: catColor,
        size: size * 0.48,
      ),
    );
  }
}
