---
version: 3.0
name: CashFlow-Editorial-Ledger-Design-System
description: |
  Editorial Ledger Vietnamese personal finance mobile UI ("Giấy ấm & Mực rừng").
  Pairs a warm ivory paper canvas (#FAF8F5) and flat hairline-bordered surfaces
  with Deep Forest Ink (#1B4D3E), muted Terracotta (#B84A39) for expenses,
  Lucide line iconography, and full Light + Dark mode support.
---

# CashFlow Design System (`DESIGN.md`)

## 1. Color Palette (Giấy ấm & Mực rừng)
- **Primary Brand (Deep Forest Ink)**: `#1B4D3E` (Dark: `#4FA387`)
- **Secondary Accent (Warm Olive Slate)**: `#6B705C` (Dark: `#9CA38F`)
- **Light Mode**:
  - **Canvas**: `#FAF8F5`
  - **Card / Sheet Surface**: `#FFFFFF`
  - **Soft Surface (Segmented Track / Inputs)**: `#F2EFE9`
  - **Hairline Border**: `#E5E0D8`
  - **Ink Primary**: `#161614`
  - **Ink Secondary**: `#52514D`
  - **Ink Muted**: `#66645E`
- **Dark Mode**:
  - **Canvas**: `#121110`
  - **Card / Sheet Surface**: `#1A1917`
  - **Soft Surface (Segmented Track / Inputs)**: `#242220`
  - **Hairline Border**: `#2E2C29`
  - **Ink Primary**: `#F4F1EA`
  - **Ink Secondary**: `#B5B1A8`
  - **Ink Muted**: `#8E8A82`
- **Semantic Status**:
  - **Income**: `#15803D` (Dark: `#4ADE80`)
  - **Expense (Terracotta)**: `#B84A39` (Dark: `#F28473`)
  - **Warning (Ochre)**: `#B45309` (Dark: `#FBBF24`)

## 2. Typography & Numbers
- Restrained weight hierarchy (`w400`, `w500`, `w600`, and `w700` reserved for masthead balance and screen titles).
- `FontFeature.tabularFigures()` on all VND currency amounts, percentages, and dates.

## 3. Shape, Spacing & Elevation
- **Spacing**: `AppSpacing` (`4, 8, 12, 16, 24, 32, 48`), `16px` page padding, `16px` card padding.
- **Border Radius**: `sm(6)`, `md(10)`, `lg(14)`, `xl(18)`, `hero(16)`, `pill(999)`.
- **Elevation**: Zero heavy drop shadows on cards (`AppShadows.card` is empty). Use `1px` hairline borders (`#E5E0D8` light / `#2E2C29` dark).

## 4. Iconography & Layout Rules
- Consistent `LucideIcons.*` line iconography throughout chrome, categories, and settings.
- 4-tab navigation (`Tổng quan`, `Sổ thu chi`, `Phân tích`, `Ví & Cài đặt`) + persistent `+ Ghi chép` FAB.
- Overflow-safe at `320×568` and `2.0x` textScale (`Wrap`, `Expanded`, `Flexible`, `FittedBox(fit: BoxFit.scaleDown)`).
