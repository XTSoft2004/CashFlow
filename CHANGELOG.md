# Changelog (Technical)

All notable technical changes to **CashFlow** are documented in this file per commit.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Conventional Commits.

## [Unreleased]

### Commit: `fix(ui,a11y): WCAG AA contrast, >=48dp tap targets, and 320x568 @ 2.0x textScale overflow hardening`
- **Audit**: Ran `flutter_a11y_agent` + `impeccable` + `unslop` + `flutter-adaptive-ui` review across all UI files.
- **Contrast (`lib/core/theme/app_colors.dart`)**: Adjusted `income` (`#007A5A`), `expense` (`#C81E2B`), `warning` (`#B45309`), `heroBarAlert` (`#FF8A93`), and category colors to meet WCAG AA >= 4.5:1 contrast.
- **Overflow & Tap Targets**:
  - Replaced rigid `Row`s with `Wrap` / `Expanded` / `Flexible` / `FittedBox` across `BalanceSummaryCard`, `CashEntryListItem`, `AnalyticsScreen`, `CategoryDonutChart`, `AutoSyncScreen`, `VietQrScannerScreen`, `TransactionsScreen`, `TransactionCalendarView`, `TransactionDetailSheet`, `TransactionMapView`, and `SettingsWalletsScreen`.
  - Enforced >= 48dp touch targets on `AddTransactionSheet` category tiles, `TransactionCalendarView` day cells, `TransactionMapView` cluster pins, and `BalanceSummaryCard` privacy toggle; added `Semantics` labels & tooltips.
- **Tests**: Added `320x568` & `2.0x textScale` stress test across all 5 tabs + Calendar + Map (`13/13` tests pass, `0` exceptions).

### Commit: `feat(app): full 5-tab Revolut/Mibi UI, edit flow, donut chart, VietQR camera screen, 3 home widgets, wallets & CSV export`
- **Design System (`DESIGN.md`, `lib/core/theme/app_colors.dart`)**:
  - Aligned CashFlow palette with `DESIGN.md` (`#4F46E5` Cobalt-Indigo primary, `#00A87E` Teal income, `#E53945` Coral expense, `#F5F6F8` canvas, `#141622` dark hero surface).
- **Domain & Data (`lib/domain/`, `lib/data/`)**:
  - Added `updateEntry(CashEntry)` across `CashEntryRepository`, `LocalCashStorageService`, `InMemoryCashEntryRepository`, and `TransactionsViewModel`.
- **UI & Features (`lib/ui/features/`)**:
  - Upgraded `AddTransactionSheet` with Mibi-style pastel category grid, Edit mode, and location presets.
  - Added `CategoryDonutChart` (`CustomPainter`) + wallet filter chips to `AnalyticsScreen`.
  - Added `VietQrScannerScreen` (camera viewfinder UI, dynamic/static QR switcher, bank app launcher, post-transfer save).
  - Upgraded `AutoSyncScreen` with 3 interactive Home Screen Widgets (`2×2` Today, `2×2` Quick QR, `4×2` Monthly Summary).
  - Added `SettingsWalletsScreen` (5th tab `Cài đặt`) with live per-wallet balances, biometric/privacy toggles, and CSV export.
- **Tests**: Added unit/widget tests for `SettingsViewModel`, `updateEntry`, 5-tab navigation, and Home Widgets; all 12 tests pass.

### Commit: `feat(prototype): defer Gmail to Phase 2, expand 14-bank parser, live HomeWidgetSnapshot, cluster radius slider & transaction detail sheet`
- **Specs (`spec-kit/specs/auto-sync-qr-widgets.md`)**:
  - Split Auto-Sync into Phase 1 (Zero-Server on-device) and Phase 2 (Deferred Gmail Auto-Forwarding via `ptn1411/pay-personal` on Cloudflare Workers).
- **Core (`lib/core/utils/`)**:
  - Expanded `BankNotificationParser` to 14 Vietnamese banks/wallets (VCB, TCB, MB, ACB, BIDV, VietinBank, TPBank, VPBank, Sacombank, MoMo, ZaloPay, Cake, Timo) with balance extraction.
  - Added `HomeWidgetSnapshot` to compute live daily/monthly totals and remaining monthly budget.
- **UI (`lib/ui/features/`)**:
  - Added `TransactionDetailSheet` for viewing full transaction metadata (photos, GPS coordinates, wallet, tags, source).
  - Added interactive cluster radius slider (`0.5 km – 5.0 km`) to `TransactionMapView`.
  - Upgraded `AutoSyncScreen` with editable VietQR input, static-QR amount confirmation, live bank notification parser tester, and live `HomeWidgetSnapshot` preview.
- **Tests**: Added unit tests for BIDV balance parsing and `HomeWidgetSnapshot`.

### Commit: `feat(prototype): spec-kit specs, rich transactions, calendar, cluster map, budgets, analytics, bank parser & VietQR prototype`
- **Specs (`spec-kit/specs/`)**:
  - Added `transactions-calendar-map.md`, `budgets-and-analytics.md`, `auto-sync-qr-widgets.md`.
- **Domain & Core (`lib/domain/`, `lib/core/`)**:
  - Extended `CashEntry` with `note`, `photoPaths`, `latitude`, `longitude`, `locationName`, `walletName`, `tags`, `source` (`CashEntrySource`).
  - Added `TransactionFilter`, `BudgetLimit`, `LocationCluster`, `BankNotificationParser`, and `VietQrParser`.
- **Data (`lib/data/`)**:
  - Updated `CashEntryDto` and `LocalCashStorageService` with rich seed data (location coordinates for clustering, sample receipt tags, wallets) while preserving baseline totals.
  - Added `InMemoryBudgetRepository` for monthly and category spending limits.
- **UI Prototype (`lib/ui/`)**:
  - Added 4-tab `MainShellScreen` (`Tổng quan`, `Giao dịch`, `Thống kê`, `Tự động`) + quick QR/Add action.
  - Built `TransactionsScreen` with 3 modes: Daily Grouped List, Monthly Calendar (photo preview + transaction count badge), and Interactive Cluster Map (grouped pins + tap-to-view transactions sheet), plus multi-criteria `TransactionFilterSheet` and `AddTransactionSheet`.
  - Built `AnalyticsScreen` with category breakdown chart, daily trend chart, multi-filter bar, and `BudgetLimit` progress cards (safe/warning/exceeded alerts).
  - Built `AutoSyncScreen` with VietQR Quick Scan -> Bank App Launcher -> Post-Transfer Save flow, Bank Notification Parser tester, Gmail On-Device/Forwarding setup guide, and Home Screen Widget previews.
- **Tests (`test/`)**:
  - Added unit tests for `BankNotificationParser`, `VietQrParser`, `BudgetLimit`, `TransactionsViewModel`, and widget tests for the 4-tab shell.
