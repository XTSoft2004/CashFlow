import 'package:flutter/widgets.dart';
import 'package:cash_flow/core/theme/app_colors.dart';

/// Primitive & semantic layout tokens on a strict 4px grid.
/// Keep all spacing, radii, and animation durations centralized here so UI
/// components never hardcode magic numbers.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;

  static const EdgeInsets pagePadding = EdgeInsets.all(md);
  static const EdgeInsets cardPadding = EdgeInsets.all(md);
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double hero = 20;
  static const double pill = 999;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius chip = BorderRadius.all(Radius.circular(pill));
}

abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
}

/// Carved outline weights shared by every framed surface.
abstract final class AppStroke {
  static const double hair = 1;
  static const double carved = 1.5;
  static const double bold = 2;

  /// Gold rule printed under indigo mastheads.
  static const double rule = 4;
}

/// Woodblock surfaces are flat: depth comes from the carved outline. Only
/// floating controls get a hard, unblurred ink edge, like a raised block.
abstract final class AppShadows {
  static List<BoxShadow> subtle(bool isLight) => const [];

  static List<BoxShadow> card(bool isLight) => const [];

  static List<BoxShadow> elevated(bool isLight) => const [
    BoxShadow(color: AppColors.ink, offset: Offset(0, 3)),
  ];
}
