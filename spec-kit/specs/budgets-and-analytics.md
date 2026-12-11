# Feature Spec: Budgets (Hạn mức) & Advanced Analytics (Thống kê)

- **Status**: In Progress (UI Prototype + Domain/Data)
- **Owner**: CashFlow Team
- **Updated**: 2026-12-10

## 1. Specify (Mục tiêu & Phạm vi)
- **User Story**:
  - Là người dùng, tôi muốn xem thống kê chi tiêu trực quan (tỷ trọng theo danh mục, xu hướng thu/chi theo ngày, top chi tiêu) với nhiều bộ lọc (thời gian, ví, danh mục, loại).
  - Tôi muốn đặt hạn mức chi tiêu tổng tháng và theo từng danh mục để nhận cảnh báo khi sắp chạm ngưỡng (75%) hoặc vượt ngưỡng (100%).
- **Acceptance Criteria**:
  - [x] Màn hình Thống kê có bộ lọc nhanh (Hôm nay / Tuần này / Tháng này / Tất cả) + lọc theo Ví & Danh mục.
  - [x] Hiển thị biểu đồ tỷ trọng danh mục & biểu đồ cột xu hướng Thu/Chi.
  - [x] Quản lý Hạn mức chi tiêu (`BudgetLimit`) với thanh tiến độ 3 mức màu (Xanh < 75%, Vàng 75%–99%, Đỏ >= 100%).
  - [x] Banner cảnh báo trên Tổng quan và trong form Thêm giao dịch khi chi tiêu chạm/vượt hạn mức.
- **Out of Scope**:
  - Push Notification nền định kỳ (sẽ tích hợp `flutter_local_notifications` ở Phase Native Integration).

## 2. Plan (Thiết kế kỹ thuật)
- **Domain**: `BudgetLimit` (`lib/domain/models/budget_limit.dart`), `BudgetStatus` enum (`safe`, `warning`, `exceeded`).
- **UI / Components**:
  - `AnalyticsScreen` (Thống kê + Hạn mức)
  - `BudgetProgressCard` (tái sử dụng `AppCard`, `AppBadge`, `AppColors`).
  - `CategoryBreakdownChart` & `CashFlowBarChart` (CustomPainter nhẹ, không kéo thêm dependency nặng).

## 3. Tasks
- [x] Domain `BudgetLimit` + `BudgetRepository`
- [x] `AnalyticsViewModel` + tính toán thống kê & cảnh báo hạn mức
- [x] UI Thống kê + Quản lý hạn mức
- [ ] Unit tests tính % hạn mức & thống kê
