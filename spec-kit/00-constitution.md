# 00 — Engineering Constitution

Tài liệu này định nghĩa các nguyên tắc bất biến của dự án **CashFlow**. Mọi PR, mọi AI Agent và mọi thành viên phải tuân thủ.

## 1. Triết lý Senior / Lazy Senior Dev (Ponytail)

1. **The best code is code never written**: Giải quyết đúng vấn đề cốt lõi với lượng code mới tối thiểu. Không thêm feature, option, config hay abstraction "để dành cho tương lai" khi chưa có yêu cầu thực tế.
2. **Dùng nền tảng trước khi thêm package**: Ưu tiên Dart/Flutter SDK (`ChangeNotifier`, `ListenableBuilder`, `ValueNotifier`, `sealed class`, `CustomScrollView`) trước khi kéo thêm thư viện ngoài. Chỉ thêm dependency khi giải quyết bài toán thực sự phức tạp (ví dụ: local DB, `go_router` khi cần deep-link đa tầng).
3. **Một nguồn sự thật (Single Source of Truth)**:
   - Spacing, Radius, Duration → `lib/core/theme/app_tokens.dart`
   - Colors → `lib/core/theme/app_colors.dart`
   - Business state → Repository / ViewModel, không nhân bản state trong Widget.
4. **Ranh giới dữ liệu rõ ràng**: Không để JSON map hay raw exception rò rỉ lên UI. Mọi lỗi kỳ vọng ở tầng Data/Domain đều đi qua `Result<T, E>`.
5. **Mọi logic phi tầm thường phải có test**: Branching, tính toán tiền bạc, parser, ViewModel state transitions phải có unit/widget test đi kèm.
6. **Ghi nhận nợ kỹ thuật minh bạch**: Nếu có giải pháp tạm có giới hạn rõ ràng, bắt buộc để comment chuẩn:
   `// shortcut: <giới hạn hiện tại>, <điều kiện cần nâng cấp>`

## 2. Những điều cấm kỵ (Non-Negotiables)

- **Cấm** gọi HTTP/DB trực tiếp từ `Widget.build()` hoặc `State`.
- **Cấm** dùng `print()` trong production code (đã khóa bằng `avoid_print: true`).
- **Cấm** hardcode màu sắc (`Color(0xFF...)`) hay kích thước (`EdgeInsets.all(16)`) rải rác trong feature widgets — phải dùng `Theme.of(context).colorScheme` và `AppSpacing` / `AppRadius`.
- **Cấm** tạo `Widget` helper dạng hàm `Widget _buildHeader()` khi widget đó có state riêng, kích thước lớn hoặc cần tái sử dụng — hãy tách thành `StatelessWidget` với `const` constructor.
- **Cấm** bỏ qua `flutter analyze` warning/info. Mọi thay đổi phải pass `flutter analyze` và `flutter test`.
