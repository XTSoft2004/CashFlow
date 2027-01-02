import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:cash_flow/core/theme/app_colors.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';

class CashFlowNavItem {
  const CashFlowNavItem({
    required this.label,
    required this.iconAsset,
  });

  final String label;
  final String iconAsset;
}

/// Paper navigation bar with a carved top edge. The add action in the middle
/// is Ốc's golden shell, which winds a little when pressed.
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

  static const double _barHeight = 66;
  static const double _shellSize = 62;

  /// How far the shell's centre sits below the bar's top edge.
  static const double _shellDrop = 19;

  @override
  Widget build(BuildContext context) {
    final mid = items.length ~/ 2;
    final tabs = [
      for (final (index, item) in items.indexed)
        Expanded(
          child: _NavTab(
            item: item,
            selected: index == selectedIndex,
            onTap: () {
              HapticFeedback.selectionClick();
              onSelect(index);
            },
          ),
        ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: const Border(
          top: BorderSide(color: AppColors.ink, width: AppStroke.bold),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: _barHeight,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...tabs.take(mid),
              if (onCenterAdd != null)
                Expanded(
                  child: _ShellAddButton(
                    tooltip: centerAddTooltip,
                    onTap: onCenterAdd!,
                  ),
                ),
              ...tabs.skip(mid),
            ],
          ),
        ),
      ),
    );
  }
}

/// A woodblock picture with its label. The current tab is in full colour under
/// a gold marker hanging from the bar's edge; the others step back.
class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  static const double _iconSize = 32;
  static const double _restingScale = 0.84;
  static const double _restingOpacity = 0.55;

  final CashFlowNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppDurations.normal;

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          children: [
            const SizedBox(height: AppStroke.bold),
            AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              width: selected ? 32 : 0,
              height: 5,
              decoration: const BoxDecoration(
                color: AppColors.gold,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(AppRadius.sm),
                ),
              ),
            ),
            const Spacer(),
            AnimatedScale(
              scale: selected ? 1 : _restingScale,
              duration: duration,
              curve: Curves.easeOutBack,
              child: AnimatedOpacity(
                opacity: selected ? 1 : _restingOpacity,
                duration: duration,
                child: Image.asset(
                  item.iconAsset,
                  width: _iconSize,
                  height: _iconSize,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
              child: SizedBox(
                height: 18,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: selected
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                      letterSpacing: 0,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _ShellAddButton extends StatefulWidget {
  const _ShellAddButton({required this.tooltip, required this.onTap});

  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_ShellAddButton> createState() => _ShellAddButtonState();
}

class _ShellAddButtonState extends State<_ShellAddButton> {
  double _turns = 0;
  bool _pressed = false;

  void _tap() {
    setState(() => _turns += 1);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    const size = CashFlowBottomNav._shellSize;
    final still = MediaQuery.disableAnimationsOf(context);

    return Tooltip(
      message: widget.tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        excludeSemantics: true,
        onTap: widget.onTap,
        // The whole column is the target: the part of the shell above the bar
        // cannot receive touches.
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _tap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Positioned(
                top: CashFlowBottomNav._shellDrop - size / 2,
                child: AnimatedScale(
                  scale: _pressed ? 0.92 : 1,
                  duration: AppDurations.fast,
                  child: SizedBox.square(
                    dimension: size,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedRotation(
                          turns: _turns,
                          duration: still
                              ? Duration.zero
                              : const Duration(milliseconds: 520),
                          curve: Curves.easeOutCubic,
                          child: const RepaintBoundary(
                            child: CustomPaint(
                              size: Size.square(size),
                              painter: _ShellPainter(),
                            ),
                          ),
                        ),
                        const Icon(
                          LucideIcons.plus,
                          size: 22,
                          color: AppColors.ink,
                        ),
                      ],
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
}

/// Golden shell seen from the side: carved rim, growth ridges, one spiral
/// groove winding into the cream coin that holds the plus sign.
class _ShellPainter extends CustomPainter {
  const _ShellPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.width / 2 - 1.5;
    final coin = outer * 0.5;
    final stroke = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, outer, Paint()..color = AppColors.gold);

    final groove = Path();
    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final angle = -math.pi * 0.35 + t * math.pi * 2;
      final radius = outer + (coin - outer) * t;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      i == 0
          ? groove.moveTo(point.dx, point.dy)
          : groove.lineTo(point.dx, point.dy);
    }
    canvas.drawPath(groove, stroke);

    final ridge = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final angle = -math.pi * 0.2 + i * 0.32;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * (outer - 1),
        center + direction * (outer - 5),
        ridge,
      );
    }

    canvas
      ..drawCircle(center, coin, Paint()..color = AppColors.cream)
      ..drawCircle(center, coin, stroke)
      ..drawCircle(center, outer, stroke);
  }

  @override
  bool shouldRepaint(_ShellPainter oldDelegate) => false;
}
