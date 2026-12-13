import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';

/// Editorial masthead header for all CashFlow screens.
class CashFlowHeader extends StatelessWidget implements PreferredSizeWidget {
  const CashFlowHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBrandMark = false,
    this.showBackButton = false,
    this.actions = const [],
  });

  final String title;
  final String? subtitle;
  final bool showBrandMark;
  final bool showBackButton;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final borderColor =
        isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder;
    final bgColor = isLight ? AppColors.lightCanvas : AppColors.darkCanvas;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final showSubtitle = subtitle != null && textScale <= 1.35;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          bottom: BorderSide(color: borderColor.withValues(alpha: 0.6)),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: preferredSize.height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                if (showBackButton) ...[
                  CashFlowHeaderAction(
                    icon: LucideIcons.arrowLeft,
                    tooltip: 'Quay lại',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const AppGap.sm(),
                ],
                if (showBrandMark) ...[
                  Container(
                    width: 36,
                    height: 36,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: AppColors.lightCard,
                      borderRadius: BorderRadius.circular(AppRadius.sm + 3),
                      border: Border.all(color: borderColor),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.sm + 1),
                      child: Image.asset(
                        'assets/branding/cashflow_logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Icon(
                          LucideIcons.bookMarked,
                          size: 16,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                  const AppGap.sm(),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          height: 1.15,
                        ),
                      ),
                      if (showSubtitle) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (actions.isNotEmpty) ...[
                  const AppGap.xs(),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < actions.length; i++) ...[
                        if (i > 0) const AppGap.xs(),
                        actions[i],
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Crisp hairline action button for [CashFlowHeader].
class CashFlowHeaderAction extends StatelessWidget {
  const CashFlowHeaderAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badgeCount = 0,
    this.highlighted = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badgeCount;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    final bgColor = highlighted
        ? scheme.primary
        : (isLight ? AppColors.lightCard : AppColors.darkCard);
    final fgColor = highlighted ? scheme.onPrimary : scheme.onSurface;
    final borderColor = highlighted
        ? scheme.primary
        : (isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: highlighted
                    ? borderColor
                    : borderColor.withValues(alpha: 0.75),
              ),
              boxShadow: highlighted ? null : AppShadows.subtle(isLight),
            ),
            child: Center(
              child: Badge(
                isLabelVisible: badgeCount > 0,
                label: Text('$badgeCount'),
                child: Icon(icon, size: 18, color: fgColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
