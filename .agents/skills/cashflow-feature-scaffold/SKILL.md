---
name: cashflow-feature-scaffold
description: Scaffold a new CashFlow feature following Spec-Kit architecture (Spec -> Domain -> Data -> ViewModel -> Atomic UI -> Tests). Use when adding any new feature or screen.
---

# CashFlow Feature Scaffold

Follow `spec-kit/01-architecture.md` and `spec-kit/04-context-and-workflow.md`:

1. **Specify first**: Copy `spec-kit/specs/TEMPLATE.md` to `spec-kit/specs/<feature>.md` and define acceptance criteria and out-of-scope items.
2. **Domain (`lib/domain/`)**:
   - Create immutable `@immutable` model(s) with `copyWith`, `==`, `hashCode`.
   - Define abstract `interface class <Feature>Repository` returning `Future<Result<T, Exception>>`.
3. **Data (`lib/data/`)**:
   - Create `<Model>Dto` with `fromJson`, `toJson`, `fromDomain`, `toDomain`.
   - Create stateless service & repository implementation mapping exceptions into `Err(...)`.
4. **ViewModel (`lib/ui/features/<feature>/view_models/`)**:
   - Create immutable `<Feature>State` + `<Feature>ViewModel extends ChangeNotifier`.
   - Inject repository via constructor; expose `state` getter and async command methods.
5. **Views & Widgets (`lib/ui/features/<feature>/views/`)**:
   - Reuse `lib/ui/components/` (`AppCard`, `AppGap`, `AppBadge`, `MetricTile`, `EmptyState`, `SectionHeader`).
   - Split feature-specific widgets into `views/widgets/`.
   - Use `ListenableBuilder` scoped tightly around reactive parts.
6. **Wire & Verify**:
   - Register in `lib/app/di/app_dependencies.dart` and `lib/app/router/app_router.dart`.
   - Add unit tests for ViewModel/Repository and widget tests for the screen.
   - Run `flutter analyze` and `flutter test`.
