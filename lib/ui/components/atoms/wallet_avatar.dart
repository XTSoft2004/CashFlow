import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_icon_catalog.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/theme/bank_catalog.dart';

/// Displays the bundled Vietnamese bank PNG logo if [walletName] matches
/// [BankCatalog], otherwise a mascot shell or the chosen [AppIconCatalog] icon.
class WalletAvatar extends StatelessWidget {
  const WalletAvatar({
    super.key,
    required this.walletName,
    this.iconKey,
    this.color,
    this.size = 32,
  });

  final String walletName;

  /// Icon the user picked. When a caller only knows the name, cash still shows
  /// its banknote and any other wallet its shell.
  final String? iconKey;
  final Color? color;
  final double size;

  /// Pictures drawn lying down: they stand alone, wider than tall.
  static const _landscapeIcons = {'banknote', 'creditCard'};

  /// Shell print whose colour is closest to the wallet's own colour.
  static String _shellFor(Color color) {
    final hsl = HSLColor.fromColor(color);
    if (hsl.saturation < 0.18) return hsl.lightness > 0.8 ? 'white' : 'cream';
    return switch (hsl.hue) {
      >= 20 && < 75 => 'gold',
      >= 75 && < 190 => 'green',
      >= 190 && < 290 => 'indigo',
      _ => 'vermilion',
    };
  }

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final iconKey =
        this.iconKey ??
        (walletName.trim().toLowerCase() == 'tiền mặt' ? 'banknote' : 'wallet');
    final logoPath = BankCatalog.logoFor(walletName);
    final effectiveColor = color ?? AppColors.walletColor(walletName);
    final borderRadius = BorderRadius.circular(
      size <= 24 ? AppRadius.sm - 2 : AppRadius.sm,
    );

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final decodedHeight = (size * dpr).round().clamp(24, 160);
    if (logoPath != null) {
      return Container(
        width: size * 1.65,
        height: size,
        padding: EdgeInsets.all(size <= 24 ? 1 : 2),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: borderRadius,
          border: Border.all(
            color: isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder,
          ),
          boxShadow: AppShadows.subtle(isLight),
        ),
        child: Image.asset(
          logoPath,
          fit: BoxFit.contain,
          cacheHeight: decodedHeight,
          errorBuilder: (_, _, _) => Icon(
            AppIconCatalog.iconFor(iconKey),
            color: effectiveColor,
            size: size * 0.56,
          ),
        ),
      );
    }

    // The default wallet icon becomes one of Ốc's shells, tinted by wallet.
    if (iconKey == 'wallet') {
      return Image.asset(
        'assets/shells/${_shellFor(effectiveColor)}.webp',
        width: size,
        height: size,
        cacheHeight: decodedHeight,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) =>
            Icon(LucideIcons.wallet, color: effectiveColor, size: size * 0.56),
      );
    }

    final iconAsset = AppIconCatalog.assetFor(iconKey);
    if (iconAsset != null && _landscapeIcons.contains(iconKey)) {
      final width = size * 1.4;
      // The square artwork has empty bands above and below; let them go.
      return SizedBox(
        width: width,
        height: size,
        child: Image.asset(
          iconAsset,
          fit: BoxFit.fitWidth,
          cacheWidth: (width * dpr).round().clamp(24, 160),
          excludeFromSemantics: true,
          errorBuilder: (_, _, _) => Icon(
            AppIconCatalog.iconFor(iconKey),
            color: effectiveColor,
            size: size * 0.56,
          ),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size <= 24 ? 1 : 3),
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: 0.12),
        borderRadius: borderRadius,
        border: Border.all(
          color: effectiveColor.withValues(alpha: 0.25),
        ),
        boxShadow: AppShadows.subtle(isLight),
      ),
      child: iconAsset != null
          ? Image.asset(
              iconAsset,
              fit: BoxFit.contain,
              cacheHeight: decodedHeight,
              errorBuilder: (_, _, _) => Icon(
                AppIconCatalog.iconFor(iconKey),
                color: effectiveColor,
                size: size * 0.56,
              ),
            )
          : Icon(
              AppIconCatalog.iconFor(iconKey),
              color: effectiveColor,
              size: size * 0.56,
            ),
    );
  }
}
