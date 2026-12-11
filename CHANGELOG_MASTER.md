# CHANGELOG MASTER — Báo cáo Tiến độ Dự án CashFlow (Dành cho Quản lý)

Tài liệu này tóm tắt kết quả từng đợt cập nhật (commit) bằng ngôn ngữ đơn giản, tập trung vào **giá trị mang lại cho người dùng** và **khả năng vận hành thực tế**.

---

## Đợt 4 — Kiểm tra Toàn diện Tràn màn hình, Cỡ chữ lớn & Chuẩn Khả năng Tiếp cận

- **Rà soát bằng Agent & Skill chuyên sâu**: Dùng `flutter_a11y_agent`, `impeccable`, `unslop` và `flutter-adaptive-ui` để kiểm tra toàn bộ giao diện trên màn hình nhỏ nhất (`320×568` kiểu iPhone SE) và khi người dùng phóng to chữ **2.0x**.
- **Những điểm đã gia cố để không bao giờ vỡ giao diện**:
  1. **Không tràn chữ / không vỡ khung**: Toàn bộ 5 tab, Lịch tháng, Bản đồ, Biểu đồ tròn, Camera VietQR và danh sách Ví tự động co giãn/xuống dòng gọn gàng ngay cả trên màn hình `320px` với cỡ chữ phóng đại `2.0x`.
  2. **Độ tương phản & Vùng bấm chuẩn**: Nâng độ tương phản màu sắc đạt chuẩn WCAG AA (`>= 4.5:1`), mở rộng vùng chạm tối thiểu `48dp` cho các nút chọn danh mục, ô lịch ngày, cụm ghim bản đồ và nút ẩn/hiện số tiền.
- **Kết quả kiểm thử tự động**: Chạy bài test ép tải `320×568 @ 2.0x` qua toàn bộ các tab — **13/13 bài test đạt 100%, không có lỗi giao diện nào**.

---

## Đợt 3 — Hoàn thiện Toàn bộ Giao diện 5 Tab, Biểu đồ Tròn, Camera QR, Ví & Xuất Dữ liệu

- **Nâng cấp Thẩm mỹ (Phong cách Revolut & Mibi)**: Áp dụng bộ màu sắc hiện đại (`#4F46E5` xanh chàm + `#00A87E` xanh ngọc + nền sáng `#F5F6F8` và thẻ tối `#141622`) đồng bộ với file thiết kế `DESIGN.md`.
- **Các tính năng mới hoàn chỉnh cho người dùng**:
  1. **Chỉnh sửa & Chọn danh mục trực quan**: Bấm vào giao dịch bất kỳ để xem chi tiết và **Chỉnh sửa** lại; form thêm/sửa dùng lưới ô màu pastel trực quan và cho phép chọn nhanh địa điểm.
  2. **Biểu đồ tròn & Lọc theo Ví**: Màn hình Thống kê có biểu đồ tròn phân bổ chi tiêu và bộ lọc theo từng ví (`Vietcombank`, `Techcombank`, `MoMo`, `Tiền mặt`).
  3. **Màn hình Camera Quét VietQR & Bộ 3 Home Widgets**: Có màn hình quét mã VietQR riêng (hỗ trợ cả QR động lẫn QR tĩnh tự nhập tiền) và đủ 3 mẫu Widget ngoài màn hình chính (`2×2 Chi hôm nay`, `2×2 Quét QR nhanh`, `4×2 Tổng hợp tháng`).
  4. **Tab Ví & Cài đặt (Tab thứ 5)**: Tự động tính số dư từng ví/ngân hàng, cài đặt khóa Vân tay/FaceID, ẩn số tiền và **Xuất dữ liệu ra file CSV**.

---

## Đợt 2 — Hoàn thiện Nâng cao Các Tính năng Trên Máy (Tạm dời phần Gmail sang Giai đoạn 2)

- **Quyết định sản phẩm**: Tạm dời tính năng đọc Gmail sang Giai đoạn 2 để tránh rào cản kiểm duyệt bảo mật CASA của Google khi mới ra mắt, tập trung hoàn thiện tối đa trải nghiệm chạy trực tiếp trên điện thoại.
- **Những nâng cấp mới cho người dùng**:
  1. **Mở rộng nhận diện 14 ngân hàng & ví điện tử VN**: Ngoài VCB/TCB/MB/MoMo, bộ đọc thông báo đã hỗ trợ thêm BIDV, VietinBank, TPBank, VPBank, Sacombank, ZaloPay, Cake, Timo và tách luôn số dư còn lại.
  2. **Bản đồ gom cụm linh hoạt**: Thêm thanh kéo điều chỉnh bán kính gom cụm (`0.5 km – 5.0 km`) và bấm vào bất kỳ giao dịch nào để xem trọn bộ chi tiết (ảnh hóa đơn, tọa độ GPS, ví, ghi chú, tags).
  3. **Quét VietQR & Thử thông báo trực tiếp**: Người dùng có thể dán thử chuỗi QR (kể cả QR tĩnh chưa có sẵn tiền để tự nhập số tiền khi chuyển xong) và dán thử tin nhắn thông báo ngân hàng để thấy app tự ghi nhận ngay lập tức.
  4. **Home Widget hiển thị số liệu thật**: Widget xem nhanh giờ tự động tính đúng tổng chi hôm nay, số lượng giao dịch trong ngày, tổng chi tháng và hạn mức còn lại.

---

## Đợt 1 — Hoàn thiện Hồ sơ Thiết kế & Dựng Giao diện Thử nghiệm Toàn diện

- **Mục tiêu đạt được**: Chuyển toàn bộ ý tưởng sản phẩm thành tài liệu thiết kế chuẩn (`spec-kit`) và dựng sẵn bộ giao diện chạy thử đầy đủ các màn hình chính để đội ngũ xem trước và góp ý.
- **Những tính năng người dùng sẽ thấy trên app**:
  1. **Ghi chép chi tiêu chi tiết hơn**: Ngoài số tiền và tên khoản chi, người dùng có thể chọn **Ví/Ngân hàng** (Tiền mặt, VCB, TCB, MoMo...), gắn **Ghi chú**, **Thẻ (Tags)**, **Ảnh chụp hóa đơn** và **Vị trí nơi chi tiêu**.
  2. **Xem giao dịch theo 3 cách linh hoạt**:
     - *Danh sách theo ngày*: Gom rõ từng ngày thu/chi bao nhiêu.
     - *Lịch theo tháng*: Nhìn trực tiếp trên từng ô ngày có **ảnh hóa đơn thu nhỏ** và **số lượng giao dịch** của ngày đó; bấm vào ngày là xem ngay chi tiết.
     - *Bản đồ chi tiêu*: Các khoản chi ở gần nhau tự động gom thành 1 cụm trên bản đồ; bấm vào cụm sẽ mở danh sách các giao dịch tại khu vực đó.
     - Kèm bộ lọc đa chiều (theo ngày, ví, danh mục, số tiền, có ảnh/vị trí).
  3. **Quét mã QR chuyển khoản nhanh & Tự lưu giao dịch**:
     - Quét mã VietQR -> Chọn app ngân hàng hay dùng (VCB, Techcombank, MBBank, ACB, MoMo) -> Nhảy thẳng vào app ngân hàng để chuyển.
     - Ngay khi chuyển xong quay lại CashFlow, app tự hiện bảng xác nhận 1 chạm để lưu lại giao dịch đó (không phải nhập tay lại từ đầu).
  4. **Tự động đọc biến động số dư từ Thông báo Ngân hàng & Gmail**:
     - Tích hợp sẵn bộ tách số tiền tự động từ tin nhắn thông báo của Vietcombank, Techcombank, MBBank, MoMo.
     - Đã thiết kế phương án kết nối Gmail **xử lý trực tiếp trên điện thoại** (không lưu thư lên server) và phương án dự phòng chuyển tiếp thư để **đảm bảo đáp ứng quy định kiểm duyệt nghiêm ngặt của Google Play / App Store**.
  5. **Thống kê & Cảnh báo Hạn mức chi tiêu**:
     - Biểu đồ tỷ trọng chi tiêu theo danh mục, xu hướng theo ngày, lọc theo nhiều điều kiện.
     - Đặt hạn mức chi tiêu theo tháng/danh mục; tự động đổi màu cảnh báo khi sắp chạm ngưỡng (75%) hoặc vượt hạn mức (100%).
  6. **Widget màn hình chính (Home Widgets)**:
     - Thiết kế sẵn mẫu Widget xem nhanh tổng chi **hôm nay / tháng này**, hạn mức còn lại và nút bấm **Quét QR / Ghi nhanh** ngay ngoài màn hình chính điện thoại.
- **Kiểm tra chất lượng**: Toàn bộ hệ thống phân tích lỗi tĩnh và kiểm thử tự động đều đạt 100%, sẵn sàng cho bước kết nối phần cứng thật (Camera, GPS, Notification Android, Google Sign-In) ở giai đoạn tiếp theo.
