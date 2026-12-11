---
name: cashflow-flutter-optimization
description: Audit and optimize Flutter UI, rendering, scrolling, memory, and concurrency in CashFlow. Use when reviewing widgets, fixing jank, or building lists/dashboards.
---

# CashFlow Flutter Optimization Checklist

Apply `spec-kit/03-flutter-optimization.md` before shipping UI or data-heavy changes:

1. **Build & Rebuild Scope**:
   - Add `const` constructors to all immutable widgets and `AppGap.*` calls.
   - Keep `ListenableBuilder` / `AnimatedBuilder` scoped to the smallest subtree that reads changing state.
   - Never sort, filter, or allocate heavy collections inside `build()`; compute in `ViewModel`.
2. **Scrolling & Lists**:
   - Prefer `CustomScrollView` + `SliverList.builder` / `SliverList.separated`.
   - Attach `ValueKey(entity.id)` to dynamic list items.
   - Avoid nested `shrinkWrap: true` and `IntrinsicHeight`/`IntrinsicWidth` inside lists.
3. **Paint & Compositing**:
   - Wrap independent complex cards/charts in `RepaintBoundary`.
   - Avoid `Opacity` widget animations (`saveLayer` overhead); use `FadeTransition` or `.withValues(alpha: ...)`.
4. **Concurrency & Lifecycle**:
   - Offload heavy JSON/analytics (>100KB) to `Isolate.run(...)`.
   - Dispose all `ChangeNotifier`, `TextEditingController`, `ScrollController`, and `StreamSubscription`.
5. **Verify**:
   - Run `flutter analyze` (strict lints enforce `const`, `unawaited_futures`, etc.).
