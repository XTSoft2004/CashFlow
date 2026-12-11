# Feature Spec: Transactions, Calendar & Location Map

- **Status**: In Progress (UI Prototype + Domain/Data)
- **Owner**: CashFlow Team
- **Updated**: 2026-12-10

## 1. Specify (Mục tiêu & Phạm vi)
- **User Story**:
  - Là người dùng quản lý chi tiêu cá nhân, tôi muốn ghi nhận đầy đủ thông tin cho mỗi giao dịch (số tiền, loại Thu/Chi, danh mục, ví/ngân hàng, ghi chú, nhiều ảnh hóa đơn, vị trí địa lý, tags, nguồn ghi nhận).
  - Tôi muốn xem giao dịch theo 3 chế độ: **Danh sách theo ngày**, **Lịch theo tháng** (có preview ảnh chụp và số lượng giao dịch của từng ngày), và **Bản đồ vị trí** (tự động gom cụm các vị trí gần nhau; bấm vào cụm hoặc điểm sẽ mở danh sách các giao dịch tại đó).
  - Tôi muốn lọc giao dịch linh hoạt theo nhiều tiêu chí (khoảng thời gian, loại Thu/Chi, danh mục, ví, khoảng tiền, có ảnh, có vị trí, từ khóa).
- **Acceptance Criteria**:
  - [x] `CashEntry` hỗ trợ `note`, `photoPaths`, `latitude`, `longitude`, `locationName`, `walletName`, `tags`, `source`.
  - [x] Danh sách theo ngày nhóm giao dịch theo từng ngày kèm tổng Thu/Chi trong ngày.
  - [x] Lịch theo tháng hiển thị thumbnail ảnh chụp (nếu có) + badge số lượng giao dịch của ngày đó + bấm vào ngày để xem danh sách chi tiết.
  - [x] Bản đồ hiển thị các điểm giao dịch, tự động gom cụm (cluster) các điểm gần nhau theo bán kính/zoom; bấm vào cụm mở BottomSheet danh sách giao dịch tại vị trí đó.
  - [x] Bộ lọc đa chiều (`TransactionFilter`) áp dụng đồng nhất cho cả 3 chế độ xem.
- **Out of Scope (Phase 1 Prototype)**:
  - Lưu ảnh thật lên cloud storage (hiện dùng local/mock preview để chạy đa nền tảng không phụ thuộc native camera permission).
  - Tile map online trả phí (dùng interactive canvas map / OpenStreetMap fallback không cần API key).

## 2. Plan (Thiết kế kỹ thuật)
- **Domain**:
  - Mở rộng `CashEntry` (`lib/domain/models/cash_entry.dart`) với `CashEntrySource` enum.
  - Thêm `TransactionFilter` (`lib/domain/models/transaction_filter.dart`).
  - Thêm `LocationCluster` helper gom cụm theo khoảng cách Haversine/Euclidean.
- **Data**:
  - Cập nhật `CashEntryDto` & `LocalCashStorageService` giữ nguyên tổng số tiền seed chuẩn để không phá test cũ, đồng thời bổ sung tọa độ mẫu & ảnh mẫu.
- **UI / Components**:
  - Tái sử dụng: `AppCard`, `AppBadge`, `AppGap`, `EmptyState`, `SectionHeader`.
  - Mới: `TransactionsScreen` với `SegmentedButton` 3 chế độ (`List`, `Calendar`, `Map`), `TransactionFilterSheet`, `TransactionCalendarView`, `TransactionMapView`, `AddTransactionSheet`.

## 3. Tasks
- [x] Mở rộng `CashEntry`, `CashEntryDto`, `TransactionFilter`
- [x] `TransactionsViewModel` + logic nhóm ngày + logic clustering vị trí + filter
- [x] UI 3 chế độ + BottomSheet thêm/lọc giao dịch
- [ ] Unit tests & Widget tests
- [ ] `flutter analyze` & `flutter test` pass

## 4. Session Handoff Notes
- **Shortcuts / Debt**:
  - `// shortcut: Interactive vector map canvas for zero-dependency cross-platform prototype; upgrade to flutter_map + flutter_map_marker_cluster when adding OSM tile network.`
