import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';
import 'package:cash_flow/ui/components/atoms/app_gap.dart';
import 'package:cash_flow/ui/features/dashboard/views/widgets/dashboard_mascot.dart';

/// One-glance budget verdict for the dashboard header.
class BudgetStatusPill extends StatelessWidget {
  const BudgetStatusPill({
    super.key,
    required this.spent,
    required this.budget,
    required this.isAmountHidden,
  });

  static const double _maxWidth = 168;

  final int spent;
  final int budget;
  final bool isAmountHidden;

  @override
  Widget build(BuildContext context) {
    final ratio = budget > 0 ? spent / budget : 0.0;
    final percent = (ratio * 100).round();
    final (icon, label, color) = switch (ratio) {
      _ when isAmountHidden => (
        LucideIcons.eyeOff,
        'Đã ẩn số tiền',
        AppColors.heroMuted,
      ),
      _ when budget <= 0 => (
        LucideIcons.gauge,
        'Chưa đặt hạn mức',
        AppColors.heroMuted,
      ),
      > 1 => (
        LucideIcons.triangleAlert,
        'Vượt hạn mức',
        AppColors.expenseDark,
      ),
      1 => (LucideIcons.gauge, 'Chạm hạn mức', AppColors.warningDark),
      >= BudgetMood.warningRatio => (
        LucideIcons.gauge,
        'Đã dùng $percent%',
        AppColors.warningDark,
      ),
      > .6 => (LucideIcons.gauge, 'Đã dùng $percent%', AppColors.incomeDark),
      _ => (LucideIcons.gauge, 'Tốt · $percent%', AppColors.incomeDark),
    };

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: AppColors.heroSurface,
            borderRadius: AppRadius.chip,
            border: Border.all(color: color, width: AppStroke.carved),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: color),
              const AppGap.xxs(),
              Text(
                label,
                maxLines: 1,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
