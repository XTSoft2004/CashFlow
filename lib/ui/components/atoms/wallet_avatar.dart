import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_icon_catalog.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/core/theme/bank_catalog.dart';

/// Displays the bundled Vietnamese bank PNG logo if [walletName] matches
/// [BankCatalog], otherwise renders a tinted [AppIconCatalog] icon.
class WalletAvatar extends StatelessWidget {
  const WalletAvatar({
    super.key,
    required this.walletName,
    this.iconKey = 'wallet',
    this.color,
    this.size = 32,
  });

  final String walletName;
  final String iconKey;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final logoPath = BankCatalog.logoFor(walletName);
    final effectiveColor = color ?? AppColors.walletColor(walletName);
    final borderRadius = BorderRadius.circular(
      size <= 24 ? AppRadius.sm - 2 : AppRadius.sm,
    );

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
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: 0.14),
        borderRadius: borderRadius,
        border: Border.all(
          color: effectiveColor.withValues(alpha: 0.25),
        ),
        boxShadow: AppShadows.subtle(isLight),
      ),
      child: Icon(
        AppIconCatalog.iconFor(iconKey),
        color: effectiveColor,
        size: size * 0.56,
      ),
    );
  }
}
