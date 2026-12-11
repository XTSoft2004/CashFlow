# CashFlow — Agent Context & Rules

Personal cash-flow management app built with Flutter (Dart 3.13+, Material 3).

## Source of Truth (`spec-kit/`)
Read the relevant doc in `spec-kit/` before making architectural or UI changes:
- `spec-kit/00-constitution.md` — Senior/Ponytail rules & non-negotiables
- `spec-kit/01-architecture.md` — Layered MVVM + Repository + `Result<T, E>` + DI
- `spec-kit/02-design-system-and-components.md` — Design Tokens & Atomic component splitting
- `spec-kit/03-flutter-optimization.md` — Build scope, Slivers, `RepaintBoundary`, Isolates
- `spec-kit/04-context-and-workflow.md` — Spec-Driven workflow & context preservation
- `spec-kit/05-skills-and-tooling.md` — Project skills & MCP servers

## Where Things Are
- `lib/app/` — Composition root (`AppDependencies`, `AppRouter`, `CashFlowApp`)
- `lib/core/` — `Result<T, E>`, `AppSpacing`/`AppRadius`/`AppColors`/`AppTheme`, formatters
- `lib/domain/` — Immutable entities & `CashEntryRepository` interfaces (pure Dart + `foundation`)
- `lib/data/` — DTOs, storage services, repository implementations
- `lib/ui/components/` — Shared Design System (`atoms/`, `molecules/`, `organisms/`)
- `lib/ui/features/` — Feature modules (`view_models/`, `views/`, `views/widgets/`)
- `.agents/skills/` — Project-local skills for scaffolding, optimization, design, context

## Running & Verifying
- Static analysis: `flutter analyze`
- Run all tests: `flutter test`
- Refresh CodeGraph index after structural edits: `codegraph index`

## Pitfalls & Rules
- Never import `data/` or `material.dart` inside `lib/domain/`.
- Never hardcode spacing, radii, or raw `Color(0xFF...)` in feature widgets; use `AppSpacing`, `AppRadius`, `Theme.of(context).colorScheme`, or `AppColors`.
- Split non-trivial UI into `StatelessWidget` with `const` constructors instead of `Widget _buildX()` methods.
- Wrap expected Data/Domain failures in `Result<T, Exception>`, never leak raw exceptions to UI.
- Mark temporary limits with `// shortcut: <limit>, <when to upgrade>`.
