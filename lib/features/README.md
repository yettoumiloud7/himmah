# `lib/features/` — Feature Modules (Feature-First)

Each subfolder is one **feature module** owning its complete vertical slice of the app: Clean Architecture (ADR-006) nested inside a Feature-First layout (ADR-007).

## The mandatory three-layer structure

Every feature is organized into exactly these three layers. `auth/` is the **canonical template** — every new feature is created by cloning this shape:

```
<feature>/
├── domain/                 # Pure Dart. NO flutter / firebase / hive imports.
│   ├── entities/           # Business objects (immutable; Freezed from M1)
│   ├── repositories/       # Repository INTERFACES (abstract contracts)
│   └── usecases/           # One class per business operation
├── data/                   # Implementations & I/O
│   ├── datasources/        # Local (Hive) + remote (Firestore) sources
│   ├── models/             # DTOs: fromJson/toJson, toHive/fromHive mappers
│   └── repositories/       # Repository IMPLEMENTATIONS (own offline/online merge)
└── presentation/           # UI & state
    ├── providers/          # Riverpod notifiers/AsyncNotifiers (ViewModels)
    ├── screens/            # Full, routable screens/pages
    └── widgets/            # Feature-local widgets (not shared)
```

The dependency direction inside a feature is always **presentation → domain ← data** (both presentation and data depend on domain; domain depends on neither). This is what makes business logic unit-testable without Flutter or Firebase (ADR-006, System Architecture §2.2).

## Feature public API — the boundary that makes Feature-First real

A feature exposes **only three things** to the rest of the app, via a barrel file `<feature>/<feature>.dart` (created per feature when it is built):
1. its public **entities**,
2. its public **repository interface(s)**,
3. its public **routes**.

Everything else — data sources, models, notifiers, internal widgets — is **private to the feature**. No feature may import another feature's `data/` or `presentation/`. A consumer feature reads another feature's data only through that feature's exposed repository interface, resolved via DI (System Architecture §2.3).

## The module dependency DAG

Per System Architecture §2.4, modules form a strict directed acyclic graph. **Base (producer) features** own a domain and never import another feature. **Consumer features** read from base features (through their public interfaces) but are never imported by them. This one-directional rule is intended to be CI-enforced (CI/CD Strategy).

| Feature | Responsibility | Role | Introduced |
|---|---|---|---|
| `auth` | Authentication, session, biometric/PIN lock. | Base | M1 |
| `profile` | User profile and app settings. | Base | M1 |
| `dashboard` | The home command-center; aggregates today's data across features. | Consumer | M1 (shell) / M2 |
| `goals` | Goal CRUD, categories, priority, recurrence, comments. | Base | M2 |
| `habits` | Habit tracking, streaks, completion calendar. | Base | M2 |
| `worship` | Prayer, Quran, Adhkar, fasting, charity tracking. | Base | M3 |
| `learning` | Learning goals and study-session tracking. | Base | M4 |
| `health` | Water, exercise, sleep, weight metrics. | Base | M4 |
| `journal` | Daily reflection, gratitude, lessons, challenges. | Base | M4 |
| `kpi` | The KPI engine: six category scores + Life Score. | Consumer | M5 |
| `reports` | Daily/weekly/monthly/yearly report generation. | Consumer | M6 |
| `gamification` | XP, levels, achievements, streak milestones. | Consumer | M6 |
| `shared_goals` | Couples sharing, permissions, comments, shared dashboard. | Consumer | M7 |
| `notifications` | Prayer/goal/health reminders + partner-interaction pushes. | Consumer | M8 |

> Only `auth/` has its internal three-layer structure scaffolded in this task, as the canonical template. Each other feature is present as its root folder (with a `.gitkeep`); its internal layers are created — by cloning the `auth/` template — in the milestone that implements it. The "Introduced" column is the planned schedule recorded for orientation, **not** a commitment made or work started in this task.
