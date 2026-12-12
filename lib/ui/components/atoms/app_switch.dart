import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';

/// Custom Editorial Ledger toggle switch replacing stock Material [Switch].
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
    final scheme = Theme.of(context).colorScheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final trackBg = value ? scheme.primary : AppColors.softSurfaceFor(context);
    final borderColor = value ? scheme.primary : AppColors.borderFor(context);
    final thumbColor = value
        ? scheme.onPrimary
        : (isLight ? AppColors.lightCard : AppColors.darkInkSecondary);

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
            width: 44,
            height: 24,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: trackBg,
              borderRadius: AppRadius.chip,
              border: Border.all(color: borderColor),
            ),
            child: AnimatedAlign(
              duration: AppDurations.fast,
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: thumbColor,
                  shape: BoxShape.circle,
                  boxShadow: AppShadows.subtle(isLight),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
