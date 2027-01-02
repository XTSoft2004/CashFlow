# 02 — Design System & Component Splitting Patterns

## 1. Design Tokens (3 tầng)

1. **Primitive & Layout Tokens** (`lib/core/theme/app_tokens.dart`):
   - `AppSpacing`: `xxs(4)`, `xs(8)`, `sm(12)`, `md(16)`, `lg(24)`, `xl(32)`, `xxl(48)`
   - `AppRadius`: `sm(8)`, `md(12)`, `lg(16)`, `pill(999)`
   - `AppStroke`: `hair(1)`, `carved(1.5)`, `bold(2)`, `rule(4)`
   - `AppDurations`: `fast(150ms)`, `normal(250ms)`
2. **Semantic Colors** (`lib/core/theme/app_colors.dart`):
   - `AppColors.income`, `AppColors.expense`, `AppColors.warning`
   - Mực khắc gỗ: `ink`, `gold`, `goldSoft`, `vermilion`, `leaf`, `cream`; trạng thái được chọn dùng `gold`/`goldSoft` với chữ `ink`.
   - Chữ trạng thái trên nền chàm dùng `incomeDark`/`expenseDark`/`warningDark`.
3. **Theme Builder** (`lib/core/theme/app_theme.dart`):
   - Cấu hình `CardThemeData`, `AppBarTheme`, typography scale nhất quán toàn app.

## 2. Phân cấp Component theo Atomic Design

```text
lib/ui/components/
├── atoms/        # Thành phần nhỏ nhất không thể chia nhỏ hơn (AppGap, AppBadge)
├── molecules/    # Tổ hợp 2-3 atoms có ý nghĩa UI rõ ràng (AppCard, MetricTile, EmptyState)
└── organisms/    # Khối giao diện dùng chung nhiều màn hình (SectionHeader, FilterBar)
```

Còn các widget **chỉ thuộc về 1 feature** (ví dụ `BalanceSummaryCard`, `CashEntryListItem`) đặt trong:
`lib/ui/features/<feature>/views/widgets/` — **không đẩy vào `ui/components/`** nếu chưa có ít nhất 2 feature dùng chung (Rule of Three).

## 3. Quy tắc tách Widget của Senior Flutter Dev

1. **Composition over Inheritance**: Không tạo `BaseScreen` hay `BaseCard` kế thừa phức tạp; dùng wrapper widget (`AppCard(child: ...)`) và slot parameters (`trailing`, `action`).
2. **Tách Widget thay vì Helper Method**:
   - ❌ `Widget _buildRow(...)` → Không có `Element` riêng, không thể `const`, làm phình `build()` cha và khiến toàn bộ cha rebuild cùng lúc.
   - ✅ `class CashEntryListItem extends StatelessWidget` → Có `const` constructor, có `Element` boundary riêng, dễ test độc lập.
3. **Khi nào cần tách Widget?**
   - Khi `build()` vượt quá ~60–80 dòng hoặc lồng quá 4 cấp.
   - Khi một phần UI có vòng đời/rebuild độc lập (ví dụ item trong list, summary card lắng nghe slice state riêng).
   - Khi UI pattern lặp lại từ 2–3 chỗ trở lên.
4. **API Design của Component**:
   - Đặt `super.key` đầu tiên.
   - Tham số bắt buộc dùng `required`, tham số tùy chọn có default hợp lý.
   - Callback đặt tên chuẩn Flutter (`onTap`, `onDelete`, `onChanged`).
   - Không truyền cả `ViewModel` vào atom/molecule; chỉ truyền dữ liệu thuần (`String`, `int`, `VoidCallback`) để component tái sử dụng được ở mọi nơi.

## 4. Quy tắc Responsive & Chống vỡ nút / tràn chữ

1. **Không nhồi ≥ 3 nút chữ trên 1 hàng mobile**: Tối đa 2 nút cạnh nhau (`Expanded` chia đều) hoặc 1 nút chính full-width ở trên + 2 nút phụ `Expanded` ở dưới.
2. **Nhãn nút luôn 1 dòng**: Mọi chữ trong `FilledButton`, `OutlinedButton`, `TextButton`, `SegmentedButton` phải dùng `maxLines: 1`, `softWrap: false`, `overflow: TextOverflow.ellipsis` hoặc `FittedBox(fit: BoxFit.scaleDown)` để nút không bao giờ tự xuống 2 dòng làm méo chiều cao.
3. **Thích ứng mọi kích thước màn hình (320px → Tablet/Desktop)**:
   - Dùng `LayoutBuilder` + `MediaQuery.textScalerOf(context)` để tự chuyển layout hoặc cuộn (`SingleChildScrollView`) khi màn hình nhỏ (`< 360dp`) hoặc `textScale > 1.35`.
   - BottomSheet giới hạn `maxWidth: 560` để gọn gàng trên màn hình lớn.
