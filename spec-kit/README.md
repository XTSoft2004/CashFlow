# CashFlow Spec-Kit

**Spec-Kit** là bộ tài liệu chuẩn mực (Source of Truth) của dự án **CashFlow**, lưu giữ toàn bộ kiến trúc, design system, quy tắc chia component, kỹ thuật tối ưu Flutter, quy trình giữ context cho AI Agent và các design patterns cấp Senior.

> **Nguyên tắc vàng**: Mọi feature mới đều phải đi qua Spec-Kit trước khi code lớn: **Specify → Plan → Tasks → Implement → Verify**.

## Mục lục Spec-Kit

| Tài liệu | Nội dung chính |
| :--- | :--- |
| [00-constitution.md](./00-constitution.md) | Hiến pháp kỹ thuật: nguyên tắc Senior/Ponytail, kỷ luật code, những điều cấm kỵ |
| [01-architecture.md](./01-architecture.md) | Kiến trúc phân tầng (UI / Domain / Data / Core / App), MVVM, Repository, `Result`, DI |
| [02-design-system-and-components.md](./02-design-system-and-components.md) | Design Tokens, Atomic Design (Atoms → Molecules → Organisms), quy tắc tách Widget |
| [03-flutter-optimization.md](./03-flutter-optimization.md) | Checklist tối ưu hiệu năng Flutter (build, layout, paint, memory, isolates, DevTools) |
| [04-context-and-workflow.md](./04-context-and-workflow.md) | Quy trình giữ Context dài hạn, CodeGraph, Skills, Spec-Driven Workflow |
| [specs/TEMPLATE.md](./specs/TEMPLATE.md) | Mẫu Spec cho từng Feature mới (`spec.md` + `plan.md` + `tasks.md`) |
