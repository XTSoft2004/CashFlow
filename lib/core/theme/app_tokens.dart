import 'package:flutter/widgets.dart';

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

/// Editorial Ledger uses flat hairline borders instead of heavy drop shadows.
/// Only floating overlays/FABs use subtle neutral elevation.
abstract final class AppShadows {
  static List<BoxShadow> subtle(bool isLight) => isLight
      ? const [
          BoxShadow(
            color: Color(0x0A161614),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ];

  static List<BoxShadow> card(bool isLight) => isLight
      ? const [
          BoxShadow(
            color: Color(0x0D0B3B31),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ]
      : const [];

  static List<BoxShadow> elevated(bool isLight) => isLight
      ? const [
          BoxShadow(
            color: Color(0x14161614),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ];
}
