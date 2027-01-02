# Changelog (Technical)

All notable technical changes to **CashFlow** are documented in this file per commit.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and Conventional Commits.

## [Unreleased]

### Merge: `origin/master` into the Ốc redesign
- **Data**: database version 6 joins two lines that each had a version 4 (`to_wallet_name` and `wallet_transfers`), from either side.
- **Transfer**: new transfers use `TransferSheet`. Transfers saved as transactions (`CashEntryType.transfer`) keep working and no longer count as spending in the calendar, widgets and PDF report.
- **Backup**: the JSON backup includes wallet transfers, loans and repayments.

### Commit: `feat(backup): transfers, loans and balance corrections in the CSV`
- **Backup**: the CSV export also holds wallet transfers, loans, repayments and balance corrections, in rows told apart by `type` with four new columns (`to_wallet`, `person`, `due_date`, `debt_id`). Importing skips what is already stored, and after "clear all transactions" ties kept loans to their wallets again. Older backup files still import; older app versions skip the new rows.

### Commit: `feat(voice): voice entry from the add sheet`
- **Voice**: "Nhập bằng giọng nói" in the add sheet opens the speech input so far reachable only from the home-screen widget, and says so when the device has none.
- **Fix**: `CashFlowMapView` redraws on resume; it stayed black after the speech dialog had covered the app.
- **Fix**: spoken amounts such as "45.000 đồng", "1.500.000 đồng", "2 triệu rưỡi" and "2 triệu 500 nghìn" are read in full.

### Commit: `feat(debt): loan book with part payments and due-date reminders`
- **Debt**: `DebtBookScreen` (who owes the user, whom the user owes, settled loans), form, part payments, detail. Opened from the add sheet, Settings, a dashboard card shown only while a loan is open, and the reminder itself.
- **Data**: `Debt` + `DebtPayment` + `DebtRepository`, tables `debts` and `debt_payments` (database version 5). Loans and payments move the chosen wallet's balance, or none; income, expense, budgets and reports ignore them. Clearing all transactions keeps the loans but detaches them from wallets. Included in the CSV backup.
- **Ledger**: loans and repayments (`DebtMove`) appear in the Giao dịch list and calendar, where a hand-and-coins mark flags their day. They follow the wallet, amount, date and search filters, never add to Thu or Chi, and open the loan when tapped. `LedgerMoveRow` is shared with transfers.
- **Android**: `DebtReminders.kt` sets inexact alarms for about 09:00 the day before and on the due date, restores them after a restart, and follows the "hide amounts in notifications" setting. A tapped reminder waits for the biometric lock.

### Commit: `feat(calendar): show the chosen day under a compact month grid`
- **Calendar**: fixed-height cells hold the day number, spending and income; empty days stay plain; colour legend added. A day with a photo shows it uncovered above the amounts. The chosen day's entries and transfers are listed under the grid instead of in a bottom sheet. Before any tap it shows today, or the latest active day of another month.
- **Fix**: pending entries no longer count in calendar day amounts, matching the month totals.

### Commit: `feat(transfer): move money between wallets`
- **Transfer**: third option in the add sheet opens `TransferSheet` (route with swap button, balance preview, quick amounts, note, recent transfers with delete).
- **Data**: `WalletTransfer` + `WalletTransferRepository`, table `wallet_transfers` (database version 4). Transfers show in the Giao dịch tab (by day and calendar, with filters, detail and swipe to delete). They shift wallet balances only; income, expense, budgets and reports ignore them. Included in the CSV backup.

### Commit: `feat(settings): edit a wallet's balance from its card`
- **Settings**: tapping a wallet card (pencil, in place of the auto-sync bolt) sets its balance. The difference is stored per wallet name (`walletAdjustments`), not as a transaction, so reports are unchanged; "Xoá toàn bộ giao dịch" clears it. Included in the CSV backup.

### Commit: `feat(settings): switch for saving the location of each transaction`
- **Settings**: `saveLocation` (default on) under "Bảo mật & Quyền riêng tư"; off means new manual and auto-recorded transactions carry no location and GPS is not read. Existing transactions keep theirs, and one transaction can still opt in from the add sheet.

### Commit: `feat(ui): woodblock redesign with the Ốc hermit-crab mascot`
- **Theme**: indigo/gold/vermilion palette on rice paper, carved outlines (`AppStroke`), Bricolage Grotesque font (OFL).
- **Mascot**: 27 poses, 20 four-frame motions, 6 wallet shells, 50 icons; `OcMascot`, `OcMotionPlayer`, `OcReaction`, `LoadErrorState`.
- **Screens**: dashboard hero with budget mood, shell add button, splash, lock, permissions, QR scanner, calendar, filters, settings, auto sync, import review.
- **Behaviour**: once a month, celebrates when last month stayed within the budget (`claimBudgetCelebration`).
- **Native**: adaptive/monochrome launcher icon, indigo launch screens, notification icon, home-widget colours, web manifest.
- **Fix**: lock screen referenced a missing logo asset.
- **Fix (map)**: removed the 3 s probe and the CARTO raster fallback (now needs an API key); OpenFreeMap loads directly, with a plain ground and pins when it cannot load within 15 s.
- **Fix (categories)**: `CategoryStyleScope` applies the user's category colour and icon in charts, lists, maps and recurring schedules.
- **Tooling**: `tool/demo_main.dart` opens the app with sample data in an empty database.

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
