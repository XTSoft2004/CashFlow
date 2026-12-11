# 05 — Skills & MCP Execution Playbook

Tài liệu hướng dẫn **chính xác Skill nào và MCP nào cần kích hoạt ở từng bước** khi phát triển dự án **CashFlow**.

> **Nguyên tắc MCP-First**: Luôn ưu tiên tra cứu qua MCP (`codegraph`, `context7`, `flutter_dart-mcp-server`, `stitch`, `git`, `appium`) thay vì đoán mò API hoặc đọc mù hàng loạt file. Nếu một task khớp với Skill, đọc `SKILL.md` của Skill đó trước khi thực thi.

---

## 1. Bản đồ thực thi theo giai đoạn (Phase → Skills → MCPs)

| Giai đoạn | Khi nào dùng | Skills cần kích hoạt | MCP Tools sử dụng |
| :--- | :--- | :--- | :--- |
| **1. Khảo sát & Giữ Context** | Bắt đầu session mới, tìm caller/callee, đánh giá ảnh hưởng trước khi sửa | `cashflow-context-keeper`<br>`context-map` | **CodeGraph**: `codegraph_explore` (điểm vào, luồng dữ liệu)<br>**Git**: `git_status`, `git_log`, `git_diff` |
| **2. Specify & Lập kế hoạch** | Thêm feature mới, tách task phức tạp, cân nhắc kiến trúc | `cashflow-feature-scaffold`<br>`planning-and-task-breakdown`<br>`idea-refine` | **Sequential Thinking**: `sequentialthinking` (so sánh phương án, phân tích phụ thuộc) |
| **3. Thiết kế UI/UX & Design System** | Thiết kế màn hình mới, phối màu, typography, micro-interactions, audit UX | **Core Design**: `ui-ux-pro-max`, `ui-ux-kit`, `light-ui-ux`, `ui-ux`<br>**Polish & Review**: `top-design`, `refactoring-ui`, `ux-heuristics`, `design-everyday-things`, `steve-jobs-design-review`<br>**Motion**: `microinteractions`, `motion`, `lottie-animations`<br>**Chia Component**: `cashflow-component-design` | **Stitch**: `list_screens`, `get_screen`, `generate_screen_from_text`, `edit_screens`, `generate_variants`, `apply_design_system` *(Project ID mặc định: `5267972160275985385`)* |
| **4. Code Flutter & Tra cứu API** | Viết Domain/Data/ViewModel/UI, thêm package, responsive, routing, i18n | `flutter-expert`<br>`flutter-apply-architecture-best-practices`<br>`flutter-build-responsive-layout`<br>`flutter-setup-declarative-routing`<br>`flutter-implement-json-serialization`<br>`flutter-use-http-package`<br>`flutter-setup-localization` | **Context7**: `resolve-library-id` → `query-docs` (tra API mới nhất)<br>**Flutter/Dart MCP**: `pub`, `pub_dev_search`, `lsp`, `analyze_files`<br>**Exa**: `web_search_exa` (khi Context7 thiếu) |
| **5. Tối ưu & Debug Runtime** | Giật/jank, overflow, vỡ giao diện đa màn hình, memory leak, lỗi runtime | `cashflow-flutter-optimization`<br>`flutter-adaptive-ui`<br>`mobile-responsiveness`<br>`flutter-visual-qa`<br>`performance-optimization`<br>`flutter-fix-layout-issues`<br>`dart-fix-runtime-errors` | **Flutter/Dart MCP**: `get_runtime_errors`, `widget_inspector`, `hot_reload`, `hot_restart`, `dtd`<br>**Marionette MCP**: soi widget tree, tap/scroll, chụp screenshot app đang chạy |
| **6. Testing, Audit & Review** | Viết test, kiểm tra bảo mật, review code trước khi xong | **Tests**: `dart-add-unit-test`, `flutter-add-widget-test`, `flutter-add-integration-test`, `dart-collect-coverage`<br>**Static & Review**: `dart-run-static-analysis`, `ponytail`, `ponytail-review`, `code-review-and-quality`, `security-audit`<br>**A11y**: `flutter_a11y_agent` (subagent) | **Flutter/Dart MCP**: `analyze_files`, `flutter_driver_command`<br>**Appium**: `select_device`, `appium_session_management`, `appium_find_element`, `appium_gesture`, `appium_screenshot` (test trên thiết bị/emulator) |

---

## 2. Project-Local Skills (`.agents/skills/`)

Các skill nằm trực tiếp trong repo, tự động ưu tiên cho dự án CashFlow:

| Skill | Đường dẫn | Mục đích |
| :--- | :--- | :--- |
| `cashflow-feature-scaffold` | `.agents/skills/cashflow-feature-scaffold/SKILL.md` | Quy trình tạo feature mới chuẩn Spec-Kit (`Spec → Domain → Data → ViewModel → Atomic UI → Tests`) |
| `cashflow-flutter-optimization` | `.agents/skills/cashflow-flutter-optimization/SKILL.md` | Checklist tối ưu hiệu năng Flutter (`const`, build scope, Slivers, `RepaintBoundary`, `Isolate.run`) |
| `flutter-adaptive-ui` | `.agents/skills/flutter-adaptive-ui/SKILL.md` | Thiết kế & sửa giao diện Flutter adaptive theo kích thước màn hình (`madteacher/mad-agents-skills`) |
| `mobile-responsiveness` | `.agents/skills/mobile-responsiveness/SKILL.md` | Audit & kiểm tra responsive trên thiết bị di động (`hoodini/ai-agents-skills`) |
| `flutter-visual-qa` | `.agents/skills/flutter-visual-qa/SKILL.md` | Visual QA & kiểm tra lỗi hiển thị Flutter (`musabekisakov-imj/flutter-design-engineer`) |
| `cashflow-component-design` | `.agents/skills/cashflow-component-design/SKILL.md` | Quy tắc chia component theo Tokens → Atoms → Molecules → Organisms → Feature Widgets |
| `cashflow-context-keeper` | `.agents/skills/cashflow-context-keeper/SKILL.md` | Giữ context xuyên suốt nhiều session, cập nhật Spec-Kit, `AGENTS.md` và đồng bộ CodeGraph |

---

## 3. Cấu hình & Cách dùng các MCP cốt lõi

1. **CodeGraph (`codegraph`)**:
   - Đã index sẵn trong `.codegraph/`.
   - **Cách dùng**: Gọi `codegraph_explore` đầu tiên khi cần hiểu một flow hoặc tìm symbol/caller/callee. Sau khi thêm/sửa cấu trúc file lớn, chạy `codegraph sync` hoặc `codegraph index`.
2. **Stitch (`stitch`)**:
   - Thiết kế UI/screen và Design System trước khi implement Flutter widget.
   - **Project ID mặc định:** `5267972160275985385` (`projects/5267972160275985385`, tên `CashFlow`) — dùng trực tiếp, không cần hỏi lại.
   - **Cách dùng**: Gọi `list_screens` / `get_screen` để xem mockup hiện có, hoặc `generate_screen_from_text` + `download_file` để lấy layout/visual reference trước khi chuyển sang `AppTokens` & Atomic Widgets.
3. **Context7 (`context7`)**:
   - **Cách dùng**: Trước khi dùng package mới (`go_router`, `drift`, `intl`, `fl_chart`, v.v.), gọi `resolve-library-id` rồi `query-docs` để lấy đúng signature theo phiên bản hiện tại, không dùng API cũ từ trí nhớ.
4. **Flutter/Dart MCP (`flutter_dart-mcp-server`)**:
   - **Cách dùng**: Dùng `analyze_files` / `lsp` để kiểm tra tĩnh, `pub` / `pub_dev_search` để quản lý package, và `widget_inspector` / `get_runtime_errors` / `hot_reload` khi app đang chạy debug.
5. **Marionette (`marionette`) & Appium (`appium`)**:
   - **Marionette**: Kết nối trực tiếp vào app Flutter đang chạy debug (`MarionetteBinding` trong `lib/main.dart`) qua VM Service URI để soi widget tree, tương tác UI, chụp screenshot và kiểm tra lỗi layout.
   - **Appium**: Khi cần kiểm thử UI/luồng thao tác trên Android Emulator hoặc thiết bị thật (`select_device` → `appium_session_management` → tương tác & `appium_screenshot`).
6. **Exa (`exa`) & Git (`git`)**:
   - **Exa**: Dùng `web_search_exa` khi gặp lỗi hiếm hoặc cần tra pattern Flutter mới ngoài repo.
   - **Git**: Dùng `git_status`, `git_diff`, `git_log` để kiểm tra thay đổi trước khi kết thúc task.
