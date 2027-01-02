import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';

/// Carved toggle switch replacing stock Material [Switch].
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final trackBg = value ? AppColors.leaf : AppColors.softSurfaceFor(context);
    const borderColor = AppColors.ink;
    final thumbColor = value ? AppColors.cream : AppColors.lightCard;

    return Semantics(
      toggled: value,
      enabled: true,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: AnimatedContainer(
            duration: AppDurations.fast,
            curve: Curves.easeOutCubic,
            width: 48,
            height: 28,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: trackBg,
              borderRadius: AppRadius.chip,
              border: Border.all(
                color: borderColor,
                width: AppStroke.carved,
              ),
            ),
            child: AnimatedAlign(
              duration: AppDurations.fast,
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 19,
                height: 19,
                decoration: BoxDecoration(
                  color: thumbColor,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: borderColor,
                    width: AppStroke.carved,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
