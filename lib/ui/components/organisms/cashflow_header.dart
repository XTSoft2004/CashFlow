import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/components/atoms/spiral_backdrop.dart';

/// Indigo masthead with the shell print and a gold rule, shared by all screens.
class CashFlowHeader extends StatelessWidget implements PreferredSizeWidget {
  const CashFlowHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBrandMark = false,
    this.showBackButton = false,
    this.actions = const [],
    this.showRule = true,
  });

  final String title;
  final String? subtitle;
  final bool showBrandMark;
  final bool showBackButton;
  final List<Widget> actions;

  /// Off when an indigo hero continues directly below and draws its own rule.
  final bool showRule;

  @override
  Size get preferredSize =>
      Size.fromHeight(_barHeight + (showRule ? AppStroke.rule : 0));

  static const double _barHeight = 60;
  static const brandAsset = 'assets/branding/cashflow_logo.png';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final showSubtitle = subtitle != null && textScale <= 1.35;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: SpiralBackdrop(
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: showRule
                ? const Border(
                    bottom: BorderSide(
                      color: AppColors.gold,
                      width: AppStroke.rule,
                    ),
                  )
                : null,
          ),
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: _barHeight,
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
                  Image.asset(
                    brandAsset,
                    width: 42,
                    height: 42,
                    filterQuality: FilterQuality.medium,
                    excludeFromSemantics: true,
                  ),
                  const AppGap.sm(),
                ],
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                            title,
                            maxLines: 1,
                            style: textTheme.titleLarge?.copyWith(
                              color: AppColors.heroOnSurface,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              height: 1.15,
                            ),
                          ),
                      ),
                      if (showSubtitle) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.heroMuted,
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
        ),
      ),
    );
  }
}

/// Outlined action button for the indigo [CashFlowHeader].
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
    final radius = BorderRadius.circular(AppRadius.md);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: highlighted ? AppColors.gold : AppColors.heroSurface,
        borderRadius: radius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: radius,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: highlighted ? AppColors.gold : AppColors.heroMuted,
                width: AppStroke.carved,
              ),
            ),
            child: Center(
              child: Badge(
                isLabelVisible: badgeCount > 0,
                label: Text('$badgeCount'),
                child: Icon(
                  icon,
                  size: 19,
                  color: highlighted ? AppColors.ink : AppColors.heroOnSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
