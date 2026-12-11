# 01 — Architecture & Design Patterns

CashFlow áp dụng **Clean Layered Architecture + MVVM** (theo chuẩn Flutter Architecture Best Practices), tổ chức theo **Hybrid Structure**: tầng `core/`, `domain/`, `data/` chia theo vai trò; tầng `ui/features/` chia theo tính năng.

## 1. Cấu trúc thư mục chuẩn

```text
lib/
├── app/                          # Composition Root (DI, Router, MaterialApp)
│   ├── app.dart
│   ├── di/app_dependencies.dart
│   └── router/app_router.dart
├── core/                         # Hạ tầng dùng chung toàn app (zero feature logic)
│   ├── result/result.dart        # Sealed Result<T, E> (Ok / Err)
│   ├── theme/                    # Design Tokens & ThemeData (light/dark)
│   └── utils/                    # Formatters, extensions thuần túy
├── domain/                       # Business Entities & Repository Contracts
│   ├── models/                   # Immutable @immutable entities + copyWith + ==/hashCode
│   └── repositories/             # Abstract interface classes
├── data/                         # Implementations of Repositories & External I/O
│   ├── models/                   # DTOs (fromJson / toJson / toDomain / fromDomain)
│   ├── services/                 # Stateless API / DB / Storage wrappers
│   └── repositories/             # Chuyển đổi DTO <-> Domain, cache, retry
├── ui/
│   ├── components/               # Shared Design System (Atoms / Molecules / Organisms)
│   └── features/                 # Feature Modules
│       └── <feature_name>/
│           ├── view_models/      # ChangeNotifier + Immutable State
│           └── views/            # Screen + Feature-specific widgets/
└── main.dart
```

## 2. Quy tắc phụ thuộc (Dependency Rule)

- `ui/` → chỉ phụ thuộc `domain/` và `core/` (không import trực tiếp `data/services` hay `data/models`).
- `data/` → phụ thuộc `domain/` (implement interfaces) và `core/`.
- `domain/` → thuần Dart + `foundation.dart` (`@immutable`), **không phụ thuộc** `material.dart`, `data/`, hay `ui/`.
- `app/` → nơi duy nhất nối `data/` vào `domain/` và `ui/` (Composition Root trong `AppDependencies`).

## 3. Design Patterns cốt lõi

### A. MVVM với Immutable State Snapshot
- `ViewModel` kế thừa `ChangeNotifier`.
- Không expose các field mutable trực tiếp; expose duy nhất 1 immutable state object (`DashboardState get state`).
- Mọi thay đổi state đi qua hàm `_emit(nextState)` gọi `notifyListeners()`.
- `View` lắng nghe bằng `ListenableBuilder` ở phạm vi **nhỏ nhất có thể** (tránh rebuild cả `Scaffold` nếu chỉ một card thay đổi).

### B. Repository + DTO Mapper Pattern
- `Service`: stateless, làm việc với raw data (JSON, SQLite row, HTTP response).
- `DTO`: chịu trách nhiệm serialize/deserialize và chuyển sang Domain Model (`toDomain()`).
- `Repository`: single source of truth, bắt `Exception` ở biên I/O và trả về `Result<T, Exception>`.

### C. Explicit `Result<T, E>` (Algebraic Data Type)
- Dùng `sealed class Result<T, E>` (`Ok` / `Err`) với exhaustive `switch` / `.when(...)`.
- Không dùng `try/catch` rải rác trên UI.

### D. Constructor Injection (Zero-Magic DI)
- Mọi dependency truyền qua constructor (`required this.repository`).
- `AppDependencies.create()` khởi tạo đồ thị phụ thuộc một lần ở root, giúp unit test và widget test dễ dàng inject mock/fake repository.
