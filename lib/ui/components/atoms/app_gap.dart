import 'package:flutter/widgets.dart';
import 'package:cash_flow/core/theme/app_tokens.dart';

/// Tokenized spacing atom to avoid magic-number SizedBox literals in layouts.
class AppGap extends StatelessWidget {
  const AppGap.xxs({super.key}) : _size = AppSpacing.xxs;
  const AppGap.xs({super.key}) : _size = AppSpacing.xs;
  const AppGap.sm({super.key}) : _size = AppSpacing.sm;
  const AppGap.md({super.key}) : _size = AppSpacing.md;
  const AppGap.lg({super.key}) : _size = AppSpacing.lg;

  final double _size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: _size, height: _size);
  }
}
