import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';

class CashFlowNavItem {
  const CashFlowNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.isCenterHighlight = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool isCenterHighlight;
}

/// Custom Emerald & Warm Slate bottom navigation bar with crisp top border,
/// upward ambient shadow, and clear single-tab active state.
class CashFlowBottomNav extends StatelessWidget {
  const CashFlowBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<CashFlowNavItem> items;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    final bgColor = isLight ? AppColors.lightCard : AppColors.darkCard;
    final borderColor =
        isLight ? AppColors.lightCardBorder : AppColors.darkCardBorder;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(top: BorderSide(color: borderColor)),
        boxShadow: [
          BoxShadow(
            color: isLight
                ? const Color(0x120B1210)
                : const Color(0x4D000000),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xxs,
            ),
            child: Row(
              children: List.generate(items.length, (index) {
                final item = items[index];
                final isSelected = index == selectedIndex;
                final activeColor = scheme.primary;
                final inactiveColor = scheme.onSurfaceVariant;

                if (item.isCenterHighlight) {
                  return Expanded(
                    child: Semantics(
                      selected: isSelected,
                      button: true,
                      label: item.label,
                      child: InkWell(
                        onTap: () => onSelect(index),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: AppDurations.fast,
                              curve: Curves.easeOutCubic,
                              width: isSelected ? 46 : 40,
                              height: 32,
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          AppColors.seed,
                                          AppColors.secondary,
                                        ],
                                      )
                                    : null,
                                color: isSelected ? null : Colors.transparent,
                                borderRadius: AppRadius.chip,
                                boxShadow: isSelected
                                    ? AppShadows.subtle(isLight)
                                    : null,
                              ),
                              child: Icon(
                                isSelected ? item.selectedIcon : item.icon,
                                size: 19,
                                color: isSelected ? Colors.white : inactiveColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.label,
                                  maxLines: 1,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: isSelected
                                            ? activeColor
                                            : inactiveColor,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return Expanded(
                  child: Semantics(
                    selected: isSelected,
                    button: true,
                    label: item.label,
                    child: InkWell(
                      onTap: () => onSelect(index),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: AppDurations.fast,
                            curve: Curves.easeOutCubic,
                            padding: EdgeInsets.symmetric(
                              horizontal: isSelected ? 14 : 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? activeColor.withValues(
                                      alpha: isLight ? 0.14 : 0.22,
                                    )
                                  : Colors.transparent,
                              borderRadius: AppRadius.chip,
                            ),
                            child: Icon(
                              isSelected ? item.selectedIcon : item.icon,
                              size: 20,
                              color: isSelected ? activeColor : inactiveColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                maxLines: 1,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: isSelected
                                          ? activeColor
                                          : inactiveColor,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
