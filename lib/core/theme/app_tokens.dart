import 'package:flutter/widgets.dart';

/// Primitive & semantic layout tokens.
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
  static const double hero = 24;
  static const double pill = 999;

  static const BorderRadius card = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius chip = BorderRadius.all(Radius.circular(pill));
}

abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
}

/// Centralized elevation & soft-shadow tokens for cards, avatars, and overlays.
abstract final class AppShadows {
  static List<BoxShadow> subtle(bool isLight) => isLight
      ? const [
          BoxShadow(
            color: Color(0x0D0B1210),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ];

  static List<BoxShadow> card(bool isLight) => isLight
      ? const [
          BoxShadow(
            color: Color(0x0F0B1210),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
          BoxShadow(
            color: Color(0x080B1210),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x47000000),
            blurRadius: 18,
            offset: Offset(0, 5),
          ),
        ];

  static List<BoxShadow> elevated(bool isLight) => isLight
      ? const [
          BoxShadow(
            color: Color(0x180B1210),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ];
}
