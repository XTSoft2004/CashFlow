import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';

/// Custom animated progress bar with crisp hairline track border.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.color,
    this.backgroundColor,
    this.height = 6,
  });

  final double value;
  final Color? color;
  final Color? backgroundColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final clamped = value.clamp(0.0, 1.0);
    final fillColor = color ?? scheme.primary;
    final trackColor = backgroundColor ?? AppColors.softSurfaceFor(context);

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: AppRadius.chip,
      ),
      child: ClipRRect(
        borderRadius: AppRadius.chip,
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: AppDurations.normal,
            curve: Curves.easeOutCubic,
            widthFactor: clamped,
            heightFactor: 1,
            child: Container(
              decoration: BoxDecoration(
                color: fillColor,
                borderRadius: AppRadius.chip,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
