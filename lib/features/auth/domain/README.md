# `auth/domain/` — Authentication Domain Layer

Pure business contracts for authentication. **No imports of `flutter`, `firebase_*`, or `hive`** — this layer compiles and unit-tests without any framework or backend present (ADR-006). It may import only the domain-safe `core/` packages (`core/error`, `core/usecase`, `core/utils`, `core/constants`).

| Folder | Contains |
|---|---|
| `entities/` | Framework-free business objects (e.g. the authenticated user, the session). Immutable; modeled with Freezed from Milestone 1. No `fromJson`/`toJson` here — serialization is a data-layer concern. |
| `repositories/` | Abstract repository **interfaces** (e.g. `AuthRepository`) describing *what* auth operations exist, returning `Result<...>` from `core/error`. Implementations live in `../data/repositories/`. |
| `usecases/` | One class per business operation (sign in, register, sign out, reset password, observe auth state, …), each depending only on a repository interface. |
