# Feature Spec: Auto-Sync (Notification, Gmail), VietQR Deep Link & Home Widgets

- **Status**: Auto-Sync implemented, device validation pending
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

## 4. Auto-Sync hiện tại

- Luồng ghi sổ chỉ nhận VND. Android lưu sự kiện từ nguồn được cấu hình vào SQLite trước khi phát cho Flutter. App xác nhận sự kiện sau khi xử lý thành công. Khoá nguồn và khoá tham chiếu được lưu cùng giao dịch trong một SQLite transaction.
- Thông báo Gmail và email chưa có tín hiệu xác thực phù hợp được đưa vào **Tự động & QR → Duyệt giao dịch tự động** nếu đọc được chiều và số tiền. Nhập email tự động đối chiếu ngân hàng của ví với ngân hàng gửi. Khi có nhiều ví cùng ngân hàng, người dùng xác nhận ví đích.
- Nháp VietQR chỉ được tự đóng nếu có đúng một khoản chi khớp ví, số tiền và thời gian. Mục chờ duyệt và nháp không tính vào số dư, phân tích, hạn mức hay bản xem trước widget.
- Gmail OAuth phân trang và lưu history cursor theo hộp thư. IMAP dùng UID cùng UIDVALIDITY. Mật khẩu IMAP cũ được chuyển sang kho bí mật của hệ điều hành khi đọc cấu hình.
- Bộ test nhận diện chứa 49 ca từ nguồn công khai hoặc điều chỉnh từ các nguồn này, cùng các ca hồi quy của dự án. Các mẫu Pay Personal được chốt theo phiên bản trong test/fixtures/pay_personal. Bộ này dùng để phát hiện hồi quy và chưa đo độ chính xác trên lưu lượng thật.
- Android có thể thu và xếp hàng khi Flutter không chạy. Lần mở app tiếp theo sẽ xử lý hàng đợi. Kiểm chứng trên thiết bị với thông báo ngân hàng và thông tin kết nối hộp thư thật vẫn cần thực hiện.

### Nguồn đối chiếu

- [Pay Personal tại bccd738](https://github.com/ptn1411/pay-personal/tree/bccd7389c5966ae845dff1fb6c2732089b7a63dd/test)
- [Auto Payment tại 67e394a](https://github.com/sinhsac/auto-payment/blob/67e394a7b261e316834e3147845d84c127b3f9b4/tests/auto-payment.test.ts)
- [Tài liệu định dạng SMS APIBox](https://apibox.io.vn/docs/vn-bank-notify/)
- [Mẫu MB có trường PS của ensure](https://thu4n.dev/posts/ensure/)
- [Đồng bộ Gmail tăng dần](https://developers.google.com/workspace/gmail/api/guides/sync) và [IMAP RFC 9051](https://www.rfc-editor.org/rfc/rfc9051.html#section-2.3.1.1)

## 5. Hiệu năng và quyền theo tính năng

- Các màn hình dùng bản đọc SQLite chung, có hiệu lực đến lần cập nhật sổ tiếp theo. Một đợt ghi gom lại một lần cập nhật các màn hình. Sổ giao dịch dựng từng dòng khi cuộn. Widget đọc tổng ngày/tháng trực tiếp từ SQLite và loại các mục chờ duyệt.
- Bản đồ gom điểm bằng phân ô không gian, tái sử dụng kết quả theo mức zoom và chỉ đưa điểm trong vùng nhìn lên lớp hiển thị khi có nhiều marker.
- Listener Android chuyển xử lý lưu trữ sang một luồng I/O tuần tự. Flutter đọc từng lô tối đa 64 thông báo và xác nhận sau khi xử lý. Lỗi một thông báo giữ hàng đó để thử lại, đồng thời cho các trang tiếp theo tiếp tục. Trạng thái đã cấp quyền và trạng thái listener đã kết nối được hiển thị riêng.
- Khi khởi động trên Android, CashFlow kiểm tra quyền đọc thông báo, hiển thị thông báo, vị trí khi dùng app và camera. Nếu thiếu quyền, màn hình checklist cập nhật tiến độ khi quay lại từ Cài đặt Android và chỉ cho vào sổ khi đã cấp đủ. Nếu đã đủ quyền, ứng dụng vào sổ qua màn chào hiện có. Đồng bộ Gmail và chọn ảnh biên lai vẫn theo thao tác riêng. Form ghi tay chỉ lấy vị trí khi người dùng bật gắn vị trí và không tạo tọa độ mặc định.
- Đã xác minh package Techcombank Mobile và Business theo Google Play. Thông báo chỉ báo biến động nhưng thiếu số tiền hiển thị trạng thái kiểm tra email hoặc lịch sử. Bộ kiểm thử thêm định dạng BIDV, Techcombank và thư MIME lớn.
- OAuth iOS cần client ID và URL callback đã đăng ký cho ứng dụng CashFlow. Hiệu năng khung hình và độ phủ thông báo thật cần đo trên đúng bản build với thiết bị và tài khoản thử nghiệm.

### Nguồn cập nhật

- [Techcombank Mobile](https://play.google.com/store/apps/details?id=vn.com.techcombank.bb.app) và [Techcombank Business](https://play.google.com/store/apps/details?id=vn.com.techcombank.bb.corp.app)
- [Ví dụ bố cục thông báo BIDV](https://pakn.dcs.vn/upload/2006974/20261123/LOI_5a123.pdf#page=1)
- [Android NotificationListenerService](https://developer.android.com/reference/android/service/notification/NotificationListenerService)
- [Cấu hình Google Sign-In iOS](https://pub.dev/packages/google_sign_in_ios#ios-integration)
