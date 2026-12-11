---
version: 2.0
name: CashFlow-Emerald-Slate-Design-System
description: |
  Modern Vietnamese personal finance mobile UI ("Emerald & Warm Slate").
  Pairs a crisp warm-slate light canvas (#F6F8F7) and pure white elevated cards (#FFFFFF)
  with a deep emerald-obsidian hero card (#0B3B34 -> #0D2B27), vibrant emerald primary (#059669),
  and full Light + Dark mode support.
---

# CashFlow Design System (`DESIGN.md`)

## 1. Color Palette (Emerald & Warm Slate)
- **Primary Brand (Emerald)**: `#059669` (pressed `#047857`, soft tint `#ECFDF5`)
- **Secondary Accent (Teal)**: `#0D9488`
- **Light Mode**:
  - **Canvas**: `#F6F8F7`
  - **Card Surface**: `#FFFFFF`
  - **Soft Surface (Chips / Inputs)**: `#EDF2F0`
  - **Hairline Border**: `#E2E8E5`
  - **Ink Primary**: `#0F172A`
  - **Ink Secondary**: `#475569`
  - **Ink Muted**: `#64748B`
- **Dark Mode**:
  - **Canvas**: `#0B1210`
  - **Card Surface**: `#131D1A`
  - **Soft Surface**: `#1B2925`
  - **Hairline Border**: `#243630`
- **Hero Balance Card (Deep Emerald Obsidian)**:
  - **Gradient**: `#0B3B34` -> `#0D2B27`
  - **On-Surface**: `#F8FAFC`
  - **Muted**: `#A7C4BD`
  - **Bar Normal**: `#1E4D45`
  - **Bar Today / Safe**: `#34D399`
  - **Bar Alert**: `#FB7185`
- **Semantic Status**:
  - **Income**: `#059669` (Dark: `#34D399`)
  - **Expense**: `#DC2626` (Dark: `#F87171`)
  - **Warning**: `#D97706` (Dark: `#FBBF24`)

## 2. Typography & Numbers
- Tight-tracked bold headings (`-0.5` to `-0.2` letter spacing) with clean Vietnamese diacritics.
- `FontFeature.tabularFigures()` on all VND currency amounts so digits align cleanly.

## 3. Shape, Spacing & Elevation
- **Spacing**: `AppSpacing` (`4, 8, 12, 16, 24, 32, 48`), `16px` page padding, `16px` card padding.
- **Border Radius**: `sm(8)`, `md(12)`, `lg(16)`, `xl(20)`, `hero(24)`, `pill(999)`.
- **Elevation**: Zero heavy drop shadows. Use `1px` hairline borders (`#E2E8E5` light / `#243630` dark).

## 4. Component & Layout Rules
- 100% Vietnamese UI copy across all 5 tabs (`Tổng quan`, `Giao dịch`, `Thống kê`, `Tự động`, `Cài đặt`) and all modals/sheets.
- Overflow-safe at `320×568` and `2.0x` textScale (`Wrap`, `Expanded`, `Flexible`, `FittedBox(fit: BoxFit.scaleDown)`).
