---
name: cashflow-component-design
description: Design and split Flutter UI components using Design Tokens and Atomic Design (Atoms, Molecules, Organisms, Feature Widgets). Use when creating or refactoring UI.
---

# CashFlow Component Design & Splitting

Follow `spec-kit/02-design-system-and-components.md`:

1. **Tokens First**:
   - Spacing: `AppSpacing` (`xxs`..`xxl`) or `AppGap.*`.
   - Radii: `AppRadius`.
   - Colors: `Theme.of(context).colorScheme` or `AppColors` (`income`, `expense`, `warning`).
2. **Placement Rules**:
   - `lib/ui/components/atoms/` — Indivisible primitives (`AppGap`, `AppBadge`).
   - `lib/ui/components/molecules/` — 2–3 atoms with clear purpose (`AppCard`, `MetricTile`, `EmptyState`).
   - `lib/ui/components/organisms/` — Cross-feature blocks (`SectionHeader`).
   - `lib/ui/features/<feature>/views/widgets/` — Single-feature widgets (`BalanceSummaryCard`, `CashEntryListItem`). Promote to `ui/components/` only on 2nd–3rd reuse (Rule of Three).
3. **Widget Extraction Rules**:
   - Replace `Widget _buildFoo()` helper methods with `StatelessWidget` classes having `const` constructors and `super.key`.
   - Keep `build()` under ~60–80 lines and nesting <= 4 levels.
   - Pass plain values and callbacks (`String`, `int`, `VoidCallback`) to shared components—never pass `ViewModel` into `ui/components/`.
