import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';

class CashFlowNavItem {
  const CashFlowNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Editorial Ledger bottom navigation bar with a prominent circular center
/// action button between the left and right navigation tabs.
class CashFlowBottomNav extends StatelessWidget {
  const CashFlowBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.items,
    this.onCenterAdd,
    this.centerAddTooltip = 'Thêm',
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<CashFlowNavItem> items;
  final VoidCallback? onCenterAdd;
  final String centerAddTooltip;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;
    final bgColor = isLight ? AppColors.lightCard : AppColors.darkCard;
    final borderColor = AppColors.borderFor(context);
    final mid = items.length ~/ 2;

    Widget buildTab(int index) {
      final item = items[index];
      final isSelected = index == selectedIndex;
      final activeColor = scheme.primary;
      final inactiveColor = scheme.onSurfaceVariant;

      return Expanded(
        child: Semantics(
          selected: isSelected,
          button: true,
          label: item.label,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(index);
            },
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: AppDurations.fast,
                  curve: Curves.easeOutCubic,
                  width: isSelected ? 24 : 0,
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 5),
                  decoration: BoxDecoration(
                    color: isSelected ? activeColor : Colors.transparent,
                    borderRadius: AppRadius.chip,
                  ),
                ),
                AnimatedScale(
                  scale: isSelected ? 1.12 : 1.0,
                  duration: AppDurations.fast,
                  curve: Curves.easeOutBack,
                  child: Icon(
                    isSelected ? item.selectedIcon : item.icon,
                    size: 20,
                    color: isSelected ? activeColor : inactiveColor,
                  ),
                ),
                const SizedBox(height: 3),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.label,
                        maxLines: 1,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: isSelected ? activeColor : inactiveColor,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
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

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          top: BorderSide(color: borderColor.withValues(alpha: 0.6)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.heroSurface.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              children: [
                for (var i = 0; i < mid; i++) buildTab(i),
                if (onCenterAdd != null)
                  _BounceCenterButton(
                    tooltip: centerAddTooltip,
                    bgColor: bgColor,
                    borderColor: borderColor,
                    onTap: onCenterAdd!,
                  ),
                for (var i = mid; i < items.length; i++) buildTab(i),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BounceCenterButton extends StatefulWidget {
  const _BounceCenterButton({
    required this.tooltip,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  final String tooltip;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  State<_BounceCenterButton> createState() => _BounceCenterButtonState();
}

class _BounceCenterButtonState extends State<_BounceCenterButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Transform.translate(
        offset: const Offset(0, -10),
        child: Tooltip(
          message: widget.tooltip,
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            label: widget.tooltip,
            excludeSemantics: true,
            onTap: widget.onTap,
            child: AnimatedScale(
              scale: _pressed ? 0.90 : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOutCubic,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.seed, AppColors.heroSurfaceEnd],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: isLight ? 0.32 : 0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTapDown: (_) => setState(() => _pressed = true),
                    onTapUp: (_) => setState(() => _pressed = false),
                    onTapCancel: () => setState(() => _pressed = false),
                    onTap: widget.onTap,
                    customBorder: const CircleBorder(),
                    child: Icon(
                      LucideIcons.plus,
                      size: 24,
                      color: scheme.onPrimary,
                    ),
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
