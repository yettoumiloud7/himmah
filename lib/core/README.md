# `lib/core/` — Shared Foundation

`core/` holds everything **cross-cutting and feature-agnostic**: code that more than one feature needs, or that the application needs before any feature exists.

**Dependency rule (ADR-007, System Architecture §2.4):** `core/` depends on **nothing** inside `features/`. Every feature may depend on `core/`; `core/` may never depend on a feature. This keeps `core/` at the bottom of the dependency graph.

**Clean Architecture note (ADR-006):** `core/` spans concerns from all three layers, so its sub-packages have different import rules. The *pure* sub-packages (`error/`, `usecase/`, `utils/`, `constants/`) contain no Flutter/Firebase imports and are therefore safe to import from a feature's **domain** layer. The *infrastructure* and *UI* sub-packages are **not** domain-safe and must only be used from the data/presentation layers.

| Folder | Responsibility | Domain-safe? |
|---|---|---|
| `config/` | Environment and app-wide configuration: build flavors, runtime config, typed accessors over Firebase Remote Config feature flags. | No |
| `constants/` | Compile-time constants with no logic: animation durations, default sizes, Hive box names, Firestore collection paths, secure-storage keys. | Yes |
| `di/` | Dependency-injection composition root — Riverpod providers wiring data sources → repositories → use cases, plus the override points used by tests (ADR-009). | No |
| `error/` | The `Failure` type hierarchy and the `Result` return type the domain layer uses to model fallible operations without throwing across layer boundaries (System Architecture §2.11). | Yes |
| `localization/` | Locale controller, text-direction (RTL/LTR) handling, and the localization delegate wiring. Translation `.arb` files live in `lib/l10n/`, not here. | No |
| `logging/` | The logging wrapper and its routing: developer console in debug, Crashlytics in release. | No |
| `network/` | Connectivity service (over `connectivity_plus`), reachability state, and the sync-status primitives the UI observes (ADR-010). | No |
| `router/` | GoRouter configuration: the route table, the `StatefulShellRoute` bottom-navigation scaffold, redirect-based auth guards, deep-link payload resolution (ADR-004, System Architecture §2.6 & §2.8). | No |
| `storage/` | Hive initialization, the encrypted-box manager, and the secure key store (over `flutter_secure_storage`) holding the local-DB AES key (ADR-005). | No |
| `sync/` | The offline-first sync engine: the persisted sync queue, background sync orchestration, and conflict resolution (ADR-010, System Architecture §2.5 & §2.7). | No |
| `theme/` | The Material 3 `ThemeData` (light & dark) and the design tokens — color, typography, spacing, elevation, radius, motion. Token *values* are owned by the Design System document. | No |
| `usecase/` | Base abstractions every feature's use cases share, e.g. a `UseCase<ReturnType, Params>` contract and a `NoParams` value (ADR-006). | Yes |
| `utils/` | Pure, dependency-free helpers and extensions: date/time, Hijri conversion helpers, formatting. No Flutter widget imports. | Yes |
| `widgets/` | Shared, feature-agnostic reusable widgets (buttons, cards, inputs, and the loading/empty/error states) built on `theme/` tokens. | No |

> These folders currently hold a `.gitkeep` so the structure is version-controlled. Each is populated by its corresponding Milestone 0 task — this task (Task 2) establishes the structure only.
