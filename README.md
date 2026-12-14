<div align="center">
  <img src="assets/branding/cashflow_logo.png" alt="CashFlow Logo" width="96" />
  <h1>CashFlow</h1>
  <p>Ứng dụng quản lý thu chi cá nhân đa nền tảng (Android & iOS) xây dựng bằng <strong>Flutter</strong>, <strong>Dart</strong> và <strong>Material 3</strong> theo kiến trúc phân lớp <strong>MVVM + Repository + Result&lt;T, E&gt;</strong>.</p>

  ![Flutter](https://img.shields.io/badge/Flutter-3.47.8-02569B?logo=flutter&logoColor=white)
  ![Dart](https://img.shields.io/badge/Dart-3.13.7-0175C2?logo=dart&logoColor=white)
  ![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-0B8765)
</div>

---

## Giao diện & Nhận diện

> Để hiển thị ảnh chụp màn hình ứng dụng trên GitHub, bạn chỉ cần chụp màn hình điện thoại (không dính khung cửa sổ/thông tin cá nhân) và lưu vào `docs/screenshots/` (`dashboard.png`, `transactions.png`, `analytics.png`, `settings.png`).

| Ngân hàng & Ví hỗ trợ | Danh mục chi tiêu |
| :---: | :---: |
| <img src="assets/banks/vcb.png" width="32" /> <img src="assets/banks/tcb.png" width="32" /> <img src="assets/banks/mb.png" width="32" /> <img src="assets/banks/acb.png" width="32" /> <img src="assets/banks/bidv.png" width="32" /> <img src="assets/banks/tpb.png" width="32" /> <img src="assets/banks/timo.png" width="32" /> <img src="assets/banks/momo.png" width="32" /> <img src="assets/banks/zalopay.png" width="32" /> | <img src="assets/categories/food.png" width="32" /> <img src="assets/categories/housing.png" width="32" /> <img src="assets/categories/transport.png" width="32" /> <img src="assets/categories/shopping.png" width="32" /> <img src="assets/categories/salary.png" width="32" /> <img src="assets/categories/other.png" width="32" /> |

---

## Tính năng chính

- **Tổng quan & Theo dõi dòng tiền**: Thẻ số dư ròng (hỗ trợ ẩn/hiện số tiền), tổng thu/chi tháng, thanh tiến độ hạn mức, biểu đồ chi tiêu 7 ngày và bản đồ chi tiêu tương tác (`maplibre_gl`).
- **Quản lý giao dịch toàn diện**:
  - Bàn phím tính tiền tích hợp (`+`, `-`, `×`, `÷`, `=`), định dạng nghìn đồng tự động.
  - Nhập nhanh bằng giọng nói trên Android và tự động gợi ý danh mục theo thói quen nhập.
  - Bộ lọc linh hoạt theo khoảng ngày, khoảng tiền, ví, danh mục và từ khóa; hỗ trợ xem dạng **Danh sách**, **Lịch** và **Bản đồ**.
  - Giao dịch định kỳ (Ngày / Tuần / Tháng / Năm) với kẹp ngày cuối tháng.
- **Tự động ghi chép & VietQR**:
  - Quét mã VietQR (`mobile_scanner`), chọn ví thanh toán và đính kèm ảnh/biên lai.
  - Đọc thông báo biến động số dư ngân hàng / ví điện tử trên Android (`NotificationListenerService`) và đồng bộ email (Gmail API / IMAP) kèm chống trùng lặp đa nguồn.
- **Thống kê & Hạn mức**: Biểu đồ tròn tỷ trọng chi tiêu theo danh mục, tỷ lệ tiết kiệm, đặt và cảnh báo hạn mức theo tháng hoặc từng danh mục.
- **Ví, Bảo mật & Sao lưu CSV đầy đủ**:
  - Quản lý nhiều ví và tự tính số dư theo ví.
  - Khóa sinh trắc học (`local_auth`: Vân tay / FaceID / PIN thiết bị) và tùy chọn ẩn số tiền trên thông báo.
  - **Xuất / Nhập dữ liệu CSV (RFC 4180)**: Lưu và khôi phục trực tiếp qua trình chọn file hệ thống Android (SAF) với đầy đủ 19 cột — bao gồm tọa độ GPS, `maps_url`, `tags`, `source`, `note` và **ảnh đính kèm mã hóa Base64** kèm thanh tiến trình khôi phục.
- **6 Android Home Screen Widget**: Hôm nay, Tổng quan tháng (kèm thanh tiến độ hạn mức/tỷ lệ thu chi), Quét VietQR, Tiến độ hạn mức, Thao tác nhanh, Giao dịch gần đây.

---

## Kiến trúc dự án

```text
lib/
├── app/            # Composition root (AppDependencies, AppRouter, CashFlowApp)
├── core/           # Result<T, E>, Design Tokens (AppColors, AppTheme, AppSpacing), CSV & Parsers
├── domain/         # Entities bất biến (CashEntry, BudgetLimit...) & Repository interfaces
├── data/           # SQLite (sqflite), Secure Storage, Notification/Gmail/Widget services
└── ui/
    ├── components/ # Shared Design System (atoms/, molecules/, organisms/)
    └── features/   # dashboard, transactions, analytics, auto_sync, settings, onboarding, shell

spec-kit/           # Tài liệu kiến trúc, design system, tối ưu hóa & quy chuẩn phát triển
```

---

## Yêu cầu môi trường & Chạy dự án

- **Flutter SDK**: `3.47.8` (`Dart ^3.13.7`)
- **Android**: JDK `21` (yêu cầu bởi `maplibre_gl`)
- **iOS**: Xcode hỗ trợ tối thiểu **iOS 15.5** (`IPHONEOS_DEPLOYMENT_TARGET = 15.5`)

```bash
# Cài dependencies
flutter pub get

# Chạy ứng dụng
flutter run

# Kiểm tra static analysis & toàn bộ unit/widget tests
flutter analyze
flutter test
```

---

## Quản lý phiên bản & CI/CD (GitHub Actions)

### Tự động tăng version theo commit
- Mỗi commit bình thường push lên `master` sẽ tự động tăng số đuôi (`PATCH`) thêm `+1` (ví dụ `1.0.10` → `1.0.11` → `1.0.12`), còn `build-number` (`versionCode`) luôn bằng tổng số commit trong repo để cài đè bản mới không bị lỗi hạ version.

### Lệnh nâng version lớn & reset đuôi về `.0`
Dùng script [`tool/bump_version.dart`](tool/bump_version.dart) để nâng `MAJOR` hoặc `MINOR` trong `pubspec.yaml` và tự động reset đuôi về `.0`:

```bash
# Nâng Major (vd: 1.0.x -> 2.0.0) và tự commit
dart run tool/bump_version.dart --commit

# Nâng Minor (vd: 1.0.x -> 1.1.0) và tự commit
dart run tool/bump_version.dart minor --commit

# Chỉ sửa pubspec.yaml để xem trước (chưa commit)
dart run tool/bump_version.dart
```

Sau khi chạy lệnh trên, chỉ cần `git push` — các commit tiếp theo sẽ tự chạy tiếp `v2.0.0` → `v2.0.1` → `v2.0.2`...

### Quy trình CI/CD
Workflow [`.github/workflows/build-mobile.yml`](.github/workflows/build-mobile.yml) tự động chạy khi push/PR vào `main` hoặc `master`:
1. **Compute Version**: Đọc `MAJOR.MINOR.BASE_PATCH` từ `pubspec.yaml`, cộng số commit kể từ lần bump gần nhất ra tên phiên bản (`v2.0.0`, `v2.0.1`...), và lấy tổng commit làm `--build-number`.
2. **Build Android (APK)**: Chạy `flutter analyze`, `flutter test` và `flutter build apk --release` trên JDK 21.
3. **Build iOS (IPA)**: Chạy `flutter test` và `flutter build ios --release --no-codesign` trên macOS runner.
4. **Package & Release**: Đóng gói artifact (`CashFlow-v<version>.apk` & `.ipa`) và tự động tạo tag + GitHub Release.
