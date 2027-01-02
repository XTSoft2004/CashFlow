import 'package:flutter/material.dart';
import 'package:cash_flow/core/theme/app_colors.dart';

/// Indigo ground with the tiling shell-spiral print behind hero surfaces.
class SpiralBackdrop extends StatelessWidget {
  const SpiralBackdrop({super.key, required this.child, this.borderRadius});

  final Widget child;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.heroSurface,
        borderRadius: borderRadius,
        image: const DecorationImage(
          image: AssetImage('assets/patterns/spirals.webp'),
          repeat: ImageRepeat.repeat,
          scale: 2.4,
          alignment: Alignment.topLeft,
        ),
      ),
      child: child,
    );
  }
}
