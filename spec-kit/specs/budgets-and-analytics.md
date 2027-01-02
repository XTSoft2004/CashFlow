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

## Báo cáo tháng PDF

- Từ tab **Thống kê**, chọn tháng và toàn bộ ví hoặc một ví, sau đó lưu PDF hoặc mở trình chia sẻ của hệ điều hành.
- PDF gồm tổng thu, tổng chi, chênh lệch, tỷ lệ tiết kiệm, số giao dịch, bảng theo danh mục, ví, ngày có giao dịch và các giao dịch chi tiết. Báo cáo toàn bộ ví thêm bảng đối chiếu chi tiêu tháng được chọn với hạn mức đang cài đặt.
- Trang đầu dùng thẻ chỉ số, biểu đồ thu chi theo nhóm ngày, thanh tỷ trọng theo danh mục và tiến độ hạn mức tổng khi có. Bảng đối chiếu và giao dịch chi tiết bắt đầu từ trang sau.
- Kỳ báo cáo tính theo giờ địa phương và chỉ gồm thu chi đã xác nhận. Chuyển khoản, vay nợ, chỉnh số dư và giao dịch chờ duyệt nằm ngoài báo cáo thu chi.
- Có thể ẩn nhãn ví và bật ghi chú giao dịch. PDF nhúng font tiếng Việt của ứng dụng, tự ngắt trang và lặp tiêu đề bảng trên trang tiếp theo.
- Đã kiểm tra thao tác lưu và mở trình chia sẻ trên emulator Android. File PDF mẫu có 62 giao dịch trên 4 trang, với tổng tiền đối chiếu khớp dữ liệu thử.
