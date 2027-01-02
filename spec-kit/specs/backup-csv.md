# Sao lưu CSV

## Đã hoàn tất

- Xuất và khôi phục giao dịch, ảnh, vị trí, chuyển khoản giữa ví, khoản vay hoặc cho vay, lịch sử trả nợ và khoản chênh lệch dùng để chỉnh số dư.
- Nhập được CSV từ phiên bản cũ. Khi nhập lại, các mục đã lưu được bỏ qua theo mã, còn khoản chỉnh số dư được bỏ qua theo tên ví.
- Tạo các ví còn thiếu theo tên trong dữ liệu đã khôi phục, dùng biểu tượng và màu mặc định. Ví đã có giữ thiết lập hiện tại.
- Các dòng chuyển khoản, vay nợ và chỉnh số dư để trống cột `signed_amount` để phép tính tổng của cột vẫn phản ánh các dòng thu chi.
- Sau khi xoá giao dịch, luồng khôi phục có thể gắn lại ví cho khoản vay và khoản trả nợ đã giữ lại. Việc gắn lại chỉ cập nhật liên kết ví còn trống của đúng bản ghi.

## Kiểm thử

- Emulator Android API 36 đã lưu CSV qua trình chọn tệp hệ thống, chọn lại chính file đó trong Downloads và khôi phục đủ 10 mục vào bản cài trống.
- Đã đối chiếu hai giao dịch, hai chuyển khoản, hai khoản vay hoặc cho vay, hai lần trả nợ và hai khoản chỉnh số dư trong SQLite. Màn hình Ví hiển thị đúng số dư của cả bốn ví, sổ vay nợ hiển thị số tiền còn lại và màn hình Giao dịch hiển thị đúng hướng chuyển của cả hai khoản.
- Khi nhập lại sau khi khởi động lại ứng dụng, cả 10 mục được bỏ qua và số lượng bản ghi giữ nguyên.

## Giới hạn hiện tại

- Luồng khôi phục nhận diện sổ vừa được đặt lại dựa trên việc giao dịch, chuyển khoản và khoản chỉnh số dư đều trống.
- Trình chọn file CSV hiện có trên Android.
