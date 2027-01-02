---
version: 4.0
name: CashFlow-Woodblock-Design-System
description: |
  Vietnamese personal finance mobile UI in a woodblock-print style ("Tranh khắc gỗ"):
  rice-paper canvas, indigo carved outlines, gold selection, and the hermit crab Ốc.
  Single light theme. Font: Bricolage Grotesque.
---

# CashFlow Design System (`DESIGN.md`)

## 1. Color Palette (Tranh khắc gỗ)
Tokens live in `lib/core/theme/app_colors.dart`; never write raw hex in widgets.
- **Ink** `#1E2357`: mastheads, outlines, primary buttons, text.
- **Gold** `#F2A71B` / **Gold soft** `#FFE2A0`: selected state, the add shell, the rule under mastheads. Text on gold is always ink.
- **Vermilion** `#E4472F`, **Leaf** `#1F8A5B`, **Cream** `#FFF1D6`: mascot inks, charts, sheet headers.
- **Surfaces**: canvas `#FBF5E6`, card `#FFFFFF`, soft `#FFF3DB`, inner border `#E6D6B0`.
- **Status text on paper**: income `#18764D`, expense `#C6351F`, warning `#9A5B00`. On ink use the `*Dark` tones.

## 2. Typography & Numbers
- Bricolage Grotesque ships Regular and Bold; use `w400` for text and `w700` for emphasis.
- `FontFeature.tabularFigures()` on all VND currency amounts, percentages, and dates.

## 3. Shape, Spacing & Elevation
- **Spacing**: `AppSpacing` (`4, 8, 12, 16, 24, 32, 48`), `16px` page padding, `16px` card padding.
- **Border Radius**: `sm(6)`, `md(10)`, `lg(14)`, `xl(18)`, `hero(16)`, `pill(999)`.
- **Elevation**: no soft shadows. Top-level cards use a `1.5px` ink outline (`AppStroke.carved`), nested boxes a `1px` tan border, floating controls a hard ink edge (`AppShadows.elevated`).

## 4. Iconography & Layout Rules
- Consistent `LucideIcons.*` line iconography throughout chrome, categories, and settings.
- 4-tab navigation (`Tổng quan`, `Giao dịch`, `Thống kê`, `Cài đặt`) with painted icons: the current tab in full colour under a gold marker, the others faded. The golden shell add button sits in the middle.
- Overflow-safe at `320×568` and `2.0x` textScale (`Wrap`, `Expanded`, `Flexible`, `FittedBox(fit: BoxFit.scaleDown)`).

## 5. Mascot "Ốc" (hermit crab)
- Still poses: `OcMascot(OcPose.x)`, one per screen state. Empty states use `EmptyState(pose:)`, load failures `LoadErrorState`.
- Motion: four-frame 2×2 sheets played by `OcMotionPlayer`. Finished actions call `OcReaction.show`; it never blocks input and the first touch dismisses it. Loops run only while work is running.
- Reduce-motion shows a single frame.
- Originals are in `docs/images/CashFlow-Oc-Complete-60/`; regenerate bundled assets and launcher icons with `python tool/build_mascot_assets.py`.
