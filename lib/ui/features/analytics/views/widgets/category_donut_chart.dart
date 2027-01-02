import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cash_flow/core/utils/currency_formatter.dart';
import 'package:cash_flow/ui/components/category_style_scope.dart';

/// Lightweight custom-painted donut chart for category expense breakdown.
class CategoryDonutChart extends StatelessWidget {
  const CategoryDonutChart({
    super.key,
    required this.breakdown,
    required this.totalExpense,
  });

  final Map<String, int> breakdown;
  final int totalExpense;

  @override
  Widget build(BuildContext context) {
    final colors = {
      for (final key in breakdown.keys) key: context.categoryColor(key),
    };
    return Semantics(
      label:
          'Biểu đồ tỷ trọng chi tiêu, tổng chi ${CurrencyFormatter.formatVnd(totalExpense)}',
      child: SizedBox(
        height: 156,
        width: 156,
        child: Stack(
          alignment: Alignment.center,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 480),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) {
                return CustomPaint(
                  size: const Size(148, 148),
                  painter: _DonutPainter(
                    breakdown: breakdown,
                    colors: colors,
                    total: totalExpense,
                    progress: progress,
                    emptyColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                );
              },
            ),
            SizedBox(
              width: 96,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Column(
                    key: ValueKey('$totalExpense-${breakdown.length}'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Tổng chi',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      Text(
                        CurrencyFormatter.formatVnd(totalExpense),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (breakdown.isNotEmpty)
                        Text(
                          '${breakdown.length} danh mục',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.breakdown,
    required this.colors,
    required this.total,
    required this.progress,
    required this.emptyColor,
  });

  final Map<String, int> breakdown;
  final Map<String, Color> colors;
  final int total;
  final double progress;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const strokeWidth = 18.0;

    final basePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = emptyColor;

    if (total <= 0 || breakdown.isEmpty) {
      canvas.drawCircle(center, radius, basePaint);
      return;
    }

    final gap = breakdown.length > 1 ? 0.04 * progress : 0.0;
    var startAngle = -math.pi / 2;
    for (final entry in breakdown.entries) {
      final sweep = (entry.value / total) * 2 * math.pi * progress;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt
        ..color = colors[entry.key]!;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        math.max(0.02, sweep - gap),
        false,
        paint,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.total != total ||
      oldDelegate.breakdown != breakdown ||
      !mapEquals(oldDelegate.colors, colors);
}
