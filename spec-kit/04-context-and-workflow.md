# 04 — Context Preservation & Spec-Driven Workflow

Mục tiêu: Dù làm việc qua nhiều phiên chat hay nhiều AI Agent khác nhau, không bao giờ mất ngữ cảnh kiến trúc, quyết định thiết kế hay quy ước code.

## 1. Hệ thống giữ Context đa tầng

1. **`AGENTS.md` (Root Anchor)**:
   - File ngắn gọn nhất, luôn được Agent đọc đầu tiên.
   - Chứa: mục tiêu repo, bản đồ thư mục, lệnh verify (`flutter analyze`, `flutter test`), các bẫy hay gặp (pitfalls), và trỏ tới `spec-kit/`.
2. **`spec-kit/` (Long-Term Memory)**:
   - Lưu toàn bộ quyết định kiến trúc, design system, optimization rules, và spec của từng feature trong `spec-kit/specs/<feature>.md`.
3. **`.agents/skills/` (Project-Local Skills)**:
   - Chứa các quy trình thao tác chuẩn (runbooks) riêng cho CashFlow để Agent kích hoạt đúng lúc.
4. **CodeGraph (`.codegraph/` + CodeGraph MCP)**:
   - Index toàn bộ symbol, call graph, dependencies của `lib/` và `test/`.
   - Trước khi sửa hoặc tìm caller/callee, Agent dùng `codegraph_explore` / `codegraph_query` thay vì đọc mò hàng loạt file.

## 2. Quy trình Spec-Driven Development (SDD) cho mỗi Feature mới

Khi bắt đầu feature mới (ví dụ: `transactions`, `budgets`, `analytics`):

1. **Specify**: Tạo `spec-kit/specs/<feature>.md` từ `spec-kit/specs/TEMPLATE.md`. Mô tả rõ user story, acceptance criteria, edge cases, và phạm vi (Out of Scope).
2. **Plan**: Thiết kế Data/Domain/UI changes, liệt kê file mới/sửa, kiểm tra xem có tái sử dụng được `ui/components/` hiện có không.
3. **Tasks**: Chia nhỏ thành các lát cắt (vertical slices) có thể verify độc lập.
4. **Implement**:
   - Domain model + Repository contract
   - Data DTO + Service + Repository impl
   - ViewModel + Unit tests
   - UI Widgets (Atoms/Molecules/Feature widgets) + Widget tests
5. **Verify & Sync**:
   - Chạy `flutter analyze` & `flutter test`.
   - Cập nhật `codegraph` index nếu cấu trúc thay đổi lớn.
   - Ghi lại mọi `shortcut:` hoặc bài học mới vào `AGENTS.md` / `spec-kit/`.

## 3. Handoff cuối phiên (Session Handoff)

Trước khi kết thúc một phiên làm việc lớn, cập nhật trạng thái vào spec của feature đang làm (Done / In Progress / Next Steps) để phiên sau tiếp nối ngay lập tức mà không cần đọc lại toàn bộ lịch sử chat.
