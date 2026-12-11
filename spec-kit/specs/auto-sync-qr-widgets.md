# Feature Spec: Auto-Sync (Notification, Gmail), VietQR Deep Link & Home Widgets

- **Status**: Spec + Interactive UI Prototype
- **Owner**: CashFlow Team
- **Updated**: 2026-12-10

## 1. Specify (Mục tiêu & Phạm vi)
- **User Story**:
  - Tôi muốn tự động bắt số tiền từ thông báo biến động số dư ngân hàng (VCB, TCB, MBBank, ACB, MoMo) và từ Gmail (`gmail.readonly` hoặc Auto-Forwarding) mà vẫn đảm bảo tuân thủ chính sách duyệt Store (Google Play / App Store).
  - Tôi muốn quét mã VietQR -> chọn app ngân hàng -> mở thẳng vào màn hình chuyển khoản của app ngân hàng đó -> khi chuyển khoản xong quay lại CashFlow có thể lưu ngay giao dịch.
  - Tôi muốn có Home Screen Widgets (xem nhanh giao dịch trong ngày, tổng tháng, nút Quét QR nhanh, nút Ghi nhanh).
- **Học hỏi từ Mibi & Nếp (QuanLyChiTieu)**:
  - Từ **Mibi**: `SpendingWidgetReceiver`, `ScanWidgetReceiver`, `WidgetMidnightReceiver` (tự reset lúc 00:00), khóa sinh trắc học, gắn vị trí tự động.
  - Từ **Nếp**: iOS Control Center / Action Extension (`LaunchScanIntent` - *"Quét QR thanh toán"* mở thẳng máy quét).

## 2. Nghiên cứu Kỹ thuật & Store Compliance

### A. Android `NotificationListenerService`
- Tham chiếu: `Chagall/notification-listener-service-example`, `daohoangson/android-notification-listener`, `jfilla/payment-notification-parser`, `apibox.io.vn/v1/vn-bank-notify`.
- Hỗ trợ RegEx parser ngay trong Dart (`BankNotificationParser`) cho:
  - Vietcombank (`com.VCB`)
  - Techcombank (`vn.com.techcombank.mb.android`)
  - MB Bank (`com.mbmobile`)
  - ACB (`com.acb.mobile`)
  - MoMo (`com.mservice.momotransfer`)
- Lưu ý iOS: Không cho đọc notification của app khác → Dùng **Apple Shortcuts Automation** (`cashflow://auto-add?...`) hoặc Gmail/Webhook.

### B. Gmail (`gmail.readonly`) & Tuân thủ Google Play / App Store
- `gmail.readonly` là **Restricted Scope** → Nếu server backend đọc/lưu raw email sẽ bắt buộc qua kiểm định **CASA Tier 2** hằng năm (tốn phí lab & 3–4 tuần).
- **Lộ trình phân chia 2 giai đoạn**:
  - **Giai đoạn 1 (Zero-Server, ưu tiên làm trước)**:
    - Không dùng server; chạy `NotificationListenerService` (Android), VietQR Deep Link, iOS Shortcuts (`cashflow://add?...`), và tùy chọn On-Device Gmail Parsing nếu cần.
  - **Giai đoạn 2 (Làm sau — Cloudflare Workers Free với `ptn1411/pay-personal`)**:
    - Tích hợp `pay-personal` (Cloudflare Workers + D1 + Email Routing) làm cổng nhận **Gmail Auto-Forwarding** & **iPhone Shortcuts Webhook**.
    - Người dùng tự cài Filter chuyển tiếp riêng email ngân hàng trên Gmail (không cần cấp quyền OAuth `gmail.readonly` cho app → né hoàn toàn kiểm định CASA khi lên Store).
    - Tận dụng sẵn bộ parser 40+ ngân hàng VN, chống trùng 2 lớp, Workers AI fallback, và Realtime WebSocket (`RealtimeHub`).

### C. Các phương thức tự động ghi chi tiêu ngân hàng khác
1. **SePay / Casso / payOS Webhook** (chính thống tại VN, nhận biến động số dư realtime).
2. **Share Sheet + OCR Biên lai** (chia sẻ ảnh chụp chuyển khoản vào CashFlow để MLKit OCR trích xuất số tiền).
3. **Apple Pay / iOS Shortcuts** (trigger tự động khi thanh toán).

### D. Quét VietQR -> Mở App Ngân hàng -> Lưu sau chuyển khoản
- Parse EMVCo / NAPAS 247 (`VietQrParser` trong Dart) lấy Bank BIN, STK, Số tiền, Nội dung.
- Deep link qua `https://dl.vietqr.io/pay?ba=...&am=...&tn=...&app={appId}` hoặc Native Scheme (`mbbank://`, `vietcombank://`, `techcombank://`, `acbmobile://`, `momo://`).
- **3 lớp lưu giao dịch sau chuyển khoản**:
  1. Lưu nháp `PendingQrTransaction` (kèm GPS) trước khi mở app ngân hàng → khi `AppLifecycleState.resumed` bật BottomSheet xác nhận 1 chạm.
  2. Tự động khớp với `NotificationListenerService` (nếu bật trên Android).
  3. Chia sẻ ảnh biên lai vào CashFlow.

## 3. Tasks
- [x] `BankNotificationParser` (Dart RegEx parser + unit tests cho VCB, TCB, MB, MoMo)
- [x] `VietQrParser` (EMVCo TLV parser + bank BIN lookup + deep link builder)
- [x] UI Prototype cho: Quét QR & Mở app ngân hàng (kèm luồng xác nhận lưu sau chuyển khoản), Cấu hình Auto-Sync (Notification + Gmail On-Device/Forwarding), và Home Widget Live Preview.
