# 03 — Flutter Performance & Optimization Guide

Tài liệu tổng hợp các kỹ thuật tối ưu hiệu năng Flutter chuẩn Senior để giữ 60/120fps và giảm RAM/battery.

## 1. Tối ưu Widget Tree & Rebuild Scope

- **Dùng `const` tối đa**: Mọi `StatelessWidget` và `EdgeInsets` / `SizedBox` / `Icon` bất biến phải có `const` (đã bật lint `prefer_const_constructors`). Flutter bỏ qua toàn bộ subtree `const` khi parent rebuild.
- **Thu hẹp phạm vi `ListenableBuilder` / `AnimatedBuilder`**: Chỉ bọc đúng widget cần đọc state thay đổi, không bọc cả `Scaffold` nếu `AppBar` hoặc `FAB` tĩnh.
- **Tách `StatefulWidget` cục bộ**: Nếu chỉ một ô nhập liệu hoặc animation nhỏ thay đổi state, giữ state đó trong widget con thay vì đẩy lên `ViewModel` toàn màn hình.
- **Tránh tạo closure/object nặng trong `build()`**: Không sort/filter list lớn trực tiếp trong `build()`; tính sẵn trong `ViewModel` hoặc cache theo state.

## 2. Tối ưu Scrolling & Layout

- **Dùng `CustomScrollView` + `SliverList.builder` / `SliverList.separated`**: Lazy-build chỉ những item đang hiển thị trên viewport.
- **Luôn gắn `ValueKey(entity.id)` cho item động** trong list có thêm/xóa/sắp xếp để Flutter tái sử dụng `Element` và `RenderObject` đúng chỗ.
- **Tránh `ShrinkWrap: true` lồng nhau** trong `ListView`: Thay bằng `SliverList` trong cùng một `CustomScrollView`.
- **Tránh `IntrinsicHeight` / `IntrinsicWidth` trong list item**: Chúng bắt buộc layout pass O(N²).

## 3. Tối ưu Paint & Compositing

- **Dùng `RepaintBoundary`**: Bọc các vùng phức tạp hoặc animate độc lập (như `BalanceSummaryCard`, biểu đồ, danh sách cuộn) để isolate layer repaint.
- **Tránh `Opacity` widget cho animation**: `Opacity` tạo `saveLayer` đắt đỏ. Dùng `FadeTransition` (cho animation) hoặc `color.withValues(alpha: ...)` (cho màu tĩnh).
- **Tránh `ClipRRect` / `BackdropFilter` lạm dụng trong list**: Chỉ clip khi thực sự cần, ưu tiên `BoxDecoration(borderRadius: ...)` hoặc `Material(borderRadius: ...)`.

## 4. Concurrency, Memory & Profiling

- **Isolates cho tác vụ nặng**: Parse JSON > 100KB, mã hóa, hoặc tính toán thống kê lớn phải chạy qua `Isolate.run(...)` để không block UI thread (16ms budget @ 60Hz, 8.3ms @ 120Hz).
- **Dispose tài nguyên**: Mọi `ChangeNotifier`, `TextEditingController`, `ScrollController`, `StreamSubscription` phải được `dispose()` / `cancel()` trong `State.dispose()` hoặc `AppDependencies.dispose()`.
- **Kiểm tra bằng Flutter DevTools**:
  - Performance overlay / Frame chart: kiểm tra UI thread vs Raster thread jank.
  - Widget Rebuild Stats: phát hiện widget rebuild thừa.
  - Memory tab: phát hiện leak khi pop route.
