# Himmah (هِمّة) — System Architecture Document

**Document Version:** 1.1
**Status:** Ready for Review
**Last Updated:** July 3, 2026
**Part of:** Phase 1 — Architecture & Product Design (Document 2 of 10)
**Documentation Standard:** This document follows the structure defined in `00_DOCUMENTATION_STANDARDS.md`.

---

## Table of Contents

1. Executive Summary
2. Detailed Design
   - 2.1 High-Level Architecture
   - 2.2 Layered Architecture
   - 2.3 Feature Architecture
   - 2.4 Module Interactions
   - 2.5 Data Flow (General Read/Write Path)
   - 2.6 Authentication Flow
   - 2.7 Sync Flow
   - 2.8 Notification Flow
   - 2.9 Shared Goal Flow
   - 2.10 AI Integration Architecture
   - 2.11 Error Handling Architecture
3. Best Practices
4. Design Decisions
5. Edge Cases
6. Risks
7. Future Considerations
8. Dependencies
9. Review Checklist
10. Approval Status

---

## 1. Executive Summary

This document defines **how Himmah's components fit together and communicate** — the structural skeleton that the Database Design Document, ERD, Navigation Architecture, and State Management Document will each build specific detail onto.

**Scope:** This document covers the system's static structure (layers, modules, how they depend on each other) and its dynamic behavior (the six flows explicitly required: authentication, sync, notification, shared goal, AI integration, and error handling). It does **not** define specific database schemas (Document 3), specific routes (Document 6), or specific provider implementations (Document 7) — those documents reference this one for the structural rules they must operate within.

**How this fits into Himmah overall:** Every architectural decision recorded in the ADR (Document 1) is a *choice of tool or pattern*. This document is where those tools are assembled into an actual system — it answers "given Flutter + Firebase + Riverpod + GoRouter + Hive + Clean Architecture + Feature-First + Repository Pattern + DI + Offline-First, what does the running system actually look like, end to end?"

**Primary audience:** Any engineer who needs to understand where a piece of logic belongs, how data physically moves through the app, or how two features are allowed (or not allowed) to talk to each other, before writing or reviewing code.

---

## 2. Detailed Design

### 2.1 High-Level Architecture

Himmah consists of three cooperating systems: the **Flutter Client** (the only system most users ever directly perceive), the **Firebase Backend** (sync, auth, and messaging infrastructure — never the primary data source, per ADR-010), and a small set of **External Services** (Islamic data providers).

```mermaid
graph TB
    subgraph Client["Flutter Application — iOS & Android"]
        direction TB
        UI[Presentation Layer]
        DOM[Domain Layer]
        DATA[Data Layer]
        LOCAL[("Hive — Local Store<br/>(Source of Truth)")]
        UI --> DOM --> DATA
        DATA <--> LOCAL
    end

    subgraph Cloud["Firebase Backend"]
        direction TB
        AUTH["Firebase Authentication"]
        FS[("Cloud Firestore<br/>(Sync / Relay Layer)")]
        STORAGE["Firebase Storage"]
        FCM["Cloud Messaging"]
        CRASH["Crashlytics"]
        ANALYTICS["Analytics"]
        RC["Remote Config"]
    end

    subgraph External["External Services"]
        direction TB
        PRAYER["Prayer Times API"]
        QURAN["Quran Data API"]
        HIJRI["Hijri Calendar API"]
    end

    DATA -->|sign in / token refresh| AUTH
    DATA -.->|background sync, queued writes| FS
    FS -.->|real-time listeners| DATA
    DATA -->|profile images, attachments| STORAGE
    DATA -->|cached on first fetch, then local| PRAYER
    DATA -->|cached on first fetch, then local| QURAN
    DATA -->|cached on first fetch, then local| HIJRI
    FCM -->|push notification| UI
    UI -->|events, opt-in only| ANALYTICS
    DATA -->|crash/error reports| CRASH
    DATA -->|feature flags, config| RC

    style LOCAL fill:#1E426B,color:#fff
    style FS fill:#C7A55A,color:#000
```

**Reading this diagram:** The solid arrow from `DATA` to `LOCAL` is bidirectional and synchronous — this is what the app actually waits on. Every arrow into `Cloud` is dotted/background — the app **never blocks the UI** waiting on these. External Services are fetched once and cached into Hive; the app does not re-fetch prayer times or Quran text on every screen load.

---

### 2.2 Layered Architecture

Per ADR-006, every feature module internally follows the same three-layer shape. This is the canonical diagram every feature's internal structure must match exactly:

```mermaid
graph LR
    subgraph Presentation
        W["Widgets / Screens"]
        P["Riverpod Notifiers<br/>(ViewModels)"]
    end
    subgraph Domain["Domain (pure Dart, no Flutter/Firebase imports)"]
        UC["Use Cases"]
        E["Entities"]
        RI["Repository Interfaces"]
    end
    subgraph Data
        RM["Repository Implementation"]
        LDS["Local Data Source<br/>(Hive)"]
        RDS["Remote Data Source<br/>(Firestore)"]
        MOD["Models / DTOs<br/>(fromJson/toJson, fromHive/toHive)"]
    end

    W --> P
    P --> UC
    UC --> E
    UC --> RI
    RI -.implemented by.-> RM
    RM --> LDS
    RM --> RDS
    LDS --> MOD
    RDS --> MOD

    style Domain fill:#F5F5F5
```

**The one rule that must never be violated:** The **Domain** layer contains zero imports of `flutter`, `firebase_*`, or `hive`. It is pure Dart. This is what makes Use Cases unit-testable without a widget test harness or a real Firebase project, and it is the architectural property the ≥80% unit test coverage NFR actually depends on.

**Concretely, for a single action** ("user marks a goal complete"):
1. `GoalCard` widget (Presentation) calls `goalNotifier.completeGoal(goalId)`.
2. `GoalNotifier` (Presentation, a Riverpod `AsyncNotifier`) calls `completeGoalUseCase.execute(goalId)`.
3. `CompleteGoalUseCase` (Domain) calls `goalRepository.completeGoal(goalId)` — it knows nothing about Hive or Firestore.
4. `GoalRepositoryImpl` (Data) writes to `GoalLocalDataSource` (Hive) immediately, then enqueues a sync job for `GoalRemoteDataSource` (Firestore).
5. The Notifier's state updates from the Hive write's return value — the UI reflects completion before any network call has even been attempted.

---

### 2.3 Feature Architecture

Each of the ~15 feature modules (per ADR-007) is a self-contained instance of the layered architecture above, living under its own folder (formalized fully in the Folder Structure Document). A feature module exposes exactly three things to the rest of the app:

| Exposed Surface | Example | Consumed By |
|---|---|---|
| **Public Entities** | `Goal`, `Habit` | Other features that need to *reference* this feature's data (e.g., KPI engine reading `Goal`) |
| **Public Repository Interface** | `GoalRepository` | Other features' Use Cases, via DI — never their own Data layer directly |
| **Public Routes** | `/goals`, `/goals/:id` | Navigation Architecture (Document 6) |

Everything else inside a feature folder (its own widgets, its own internal-only use cases, its Data layer implementation details) is **not** imported by any other feature. This boundary is what makes "Feature-First" actually mean something architecturally, rather than just being a folder-naming convention.

---

### 2.4 Module Interactions

Some features are necessarily *consumers* of other features' data — the KPI engine cannot calculate a Worship Score without reading prayer completion data. The dependency graph must remain a strict DAG (directed acyclic graph) — no feature may depend, even indirectly, on a feature that depends on it.

```mermaid
graph TD
    CORE["core / shared<br/>(design system, utils, base widgets,<br/>connectivity, locale, theme)"]

    AUTH["auth"]
    PROFILE["profile"]
    GOALS["goals"]
    HABITS["habits"]
    WORSHIP["worship"]
    LEARNING["learning"]
    HEALTH["health"]
    JOURNAL["journal"]
    KPI["kpi"]
    SHARED["shared_goals"]
    GAME["gamification"]
    NOTIF["notifications"]

    AUTH --> CORE
    PROFILE --> CORE
    GOALS --> CORE
    HABITS --> CORE
    WORSHIP --> CORE
    LEARNING --> CORE
    HEALTH --> CORE
    JOURNAL --> CORE
    KPI --> CORE
    SHARED --> CORE
    GAME --> CORE
    NOTIF --> CORE

    KPI --> GOALS
    KPI --> HABITS
    KPI --> WORSHIP
    KPI --> LEARNING
    KPI --> HEALTH
    KPI --> SHARED

    SHARED --> GOALS
    GAME --> GOALS
    GAME --> HABITS
    GAME --> WORSHIP
    NOTIF --> GOALS
    NOTIF --> WORSHIP
    NOTIF --> SHARED

    style CORE fill:#1E426B,color:#fff
    style KPI fill:#C7A55A,color:#000
```

**Reading this diagram:** `core` has no dependents pointing into feature modules — it depends on nothing, and everything may depend on it. `KPI`, `shared_goals`, `gamification`, and `notifications` are **consumer** modules — they read from `goals`, `habits`, `worship`, `learning`, and `health`, but **none of those five base modules import anything from KPI, shared_goals, gamification, or notifications.** This one-directional rule is what allows the Worship module, for example, to be built, tested, and shipped completely independently of whether the KPI engine exists yet.

**Enforcement:** This dependency direction is not just documentation — it is enforced via Dart's `import` rules and verified in CI (see CI/CD Strategy, Document 10) using a lint rule that fails the build if a "base" module imports a "consumer" module.

---

### 2.5 Data Flow (General Read/Write Path)

This is the canonical request/response shape every feature's CRUD operations follow — the concrete mechanics behind the "Goal completion" walkthrough in §2.2, generalized.

```mermaid
sequenceDiagram
    participant U as User
    participant W as Widget
    participant Pv as Riverpod Notifier
    participant UC as Use Case
    participant R as Repository
    participant H as Hive (Local)
    participant Q as Sync Queue (Hive box)
    participant F as Firestore (Remote)

    U->>W: performs action
    W->>Pv: call method
    Pv->>UC: execute(params)
    UC->>R: repository method
    R->>H: write (instant, synchronous)
    H-->>R: ack
    R->>Q: enqueue sync job
    R-->>UC: success (optimistic)
    UC-->>Pv: success
    Pv-->>W: state rebuilt
    W-->>U: UI updates immediately

    Note over Q,F: Background, never blocks the steps above
    Q->>F: push when connectivity available
    alt success
        F-->>Q: ack, remove from queue
    else failure
        F-->>Q: error
        Q->>Q: retry with exponential backoff
    end
```

**Why this exact shape, every time:** Consistency here is what makes the offline-first guarantee (ADR-010) actually true across all ~20 repositories rather than true only for the ones a developer remembered to implement carefully. Every Repository implementation follows this identical pattern, parameterized only by which Hive box and which Firestore collection it touches.

---

### 2.6 Authentication Flow

```mermaid
sequenceDiagram
    participant U as User
    participant App
    participant Bio as Biometric API (OS)
    participant FBAuth as Firebase Authentication
    participant SecureLocal as Secure Local Storage<br/>(encrypted Hive box)

    U->>App: Open app
    App->>SecureLocal: check cached session
    alt Session cached & valid
        SecureLocal-->>App: session restored
        App->>App: bootstrap user-scoped providers
    else No cached session
        App->>U: show login/register screen
        U->>App: enter credentials OR trigger biometric
        opt Biometric enabled
            App->>Bio: authenticate
            Bio-->>App: success/failure
        end
        App->>FBAuth: signIn(credentials) / signInWithCredential()
        FBAuth-->>App: ID token + refresh token
        App->>SecureLocal: cache session (encrypted)
        App->>App: bootstrap user-scoped providers
    end

    loop Token lifecycle
        App->>FBAuth: silent refresh (handled by FlutterFire SDK)
        alt Online
            FBAuth-->>App: new ID token
        else Offline
            App->>SecureLocal: continue using cached session
            Note over App: All local reads/writes still work —<br/>only remote sync pauses until reconnect
        end
    end
```

**Key architectural point:** Authentication state gates **remote sync**, never **local functionality**. A user with an expired token sitting offline can still create goals, complete prayers, and write journal entries indefinitely — those writes simply queue (per §2.5) until the token can silently refresh on reconnect. This is a direct, deliberate consequence of ADR-010.

---

### 2.7 Sync Flow

This expands the background half of §2.5 specifically for the case that makes synchronization genuinely hard: two devices (or a user and their partner) modifying related data while one or both are offline.

```mermaid
sequenceDiagram
    participant D1 as Device A (User)
    participant Q1 as Sync Queue A
    participant FS as Firestore
    participant Q2 as Sync Queue B
    participant D2 as Device B (Partner)

    Note over D1,D2: Normal case — sequential, no conflict
    D1->>Q1: enqueue change (goal.notes, ts=T1)
    Q1->>FS: push (online)
    FS-->>Q1: accepted, server_ts=T1'
    FS->>D2: real-time listener fires
    D2->>D2: merge into local Hive, UI updates

    Note over D1,D2: Conflict case — concurrent offline edits
    D1->>Q1: enqueue change A (field: status, ts=T2)
    D2->>Q2: enqueue change B (field: status, ts=T3)
    D2->>FS: push change B first (D2 reconnects first)
    FS-->>Q2: accepted, status=B
    D1->>FS: push change A (D1 reconnects later)
    FS->>FS: detect existing newer write on same field
    FS-->>Q1: reject with current server state
    Q1->>Q1: apply resolution strategy:<br/>last-write-wins by server timestamp
    Q1->>D1: update local Hive to match server
    D1->>D1: UI reconciles silently (non-critical field)

    Note over D1: If field is "ownership" or "visibility"<br/>(high-stakes), flag for user instead of silent resolve
```

**Resolution strategy, precisely stated:** Per-field last-write-wins by server timestamp is the default for all fields. Two field categories are explicitly excluded from silent resolution and instead surface a lightweight in-app prompt: **goal visibility/sharing status** and **goal ownership/deletion**, because silently overwriting a sharing decision has relationship consequences a timestamp shouldn't decide alone. This distinction is a Design Decision recorded formally in §4.

---

### 2.8 Notification Flow

```mermaid
flowchart TD
    A["Trigger Source"] --> B{"Type?"}
    B -->|"Deterministic & time-based<br/>(prayer, water, custom reminder)"| C["Computed client-side,<br/>scheduled via flutter_local_notifications"]
    B -->|"Server-driven & cross-device<br/>(partner comment, shared goal completed,<br/>weekly report ready)"| D["Firestore trigger / Cloud Function"]
    D --> E["Firebase Cloud Messaging"]
    C --> F["OS Notification Tray"]
    E --> F
    F --> G["User taps notification"]
    G --> H["GoRouter deep link resolves payload"]
    H --> I["Relevant screen opens<br/>(e.g., specific goal, comment thread)"]
```

**Why notifications split this way:** Prayer times, water reminders, and custom goal reminders are entirely knowable on-device in advance (per ADR-010, they must work with zero connectivity) — these are scheduled locally and never touch the network. Partner-interaction notifications are inherently cross-device events that one device cannot know about until the other device's action reaches the server — these necessarily go through Firestore/FCM. This split is a Design Decision recorded in §4.

---

### 2.9 Shared Goal Flow

```mermaid
sequenceDiagram
    participant Owner as Goal Owner
    participant OwnerApp as App (Owner Device)
    participant FS as Firestore
    participant PartnerApp as App (Partner Device)
    participant Partner as Partner

    Owner->>OwnerApp: set goal visibility = "Shared"
    OwnerApp->>FS: update goal.visibility,<br/>add partnerUid to goal.sharedWith[]
    FS->>PartnerApp: real-time listener on<br/>"goals shared with me" query fires
    PartnerApp->>PartnerApp: goal appears in Shared Dashboard (read-only)

    Owner->>OwnerApp: mark shared goal complete
    OwnerApp->>FS: write completion + increment streak
    FS->>PartnerApp: real-time update
    FS-->>PartnerApp: trigger notification (per §2.8)
    PartnerApp->>Partner: "Owner completed [goal]"

    Partner->>PartnerApp: write supportive comment
    PartnerApp->>FS: write comment (subcollection)
    FS->>OwnerApp: real-time update + notification
    OwnerApp->>Owner: "Partner commented: ..."
```

**Permission enforcement point:** The partner's read access to a shared goal is enforced by **Firestore Security Rules** (detailed in the Database Design Document), not merely by client-side UI hiding. A partner's client could not read a goal's data even if it tried, unless that goal's `sharedWith` array contains the partner's UID. The Partner write path (comments) is similarly rule-gated to "may create a comment on goals where I am in `sharedWith`," never "may edit the goal itself."

---

### 2.10 AI Integration Architecture

Per the PRD's AI Readiness requirements, V1.0 ships with **zero AI dependencies**, but the architecture must not need to change shape when AI features arrive in V2.0+. This is achieved by defining the AI boundary as a Domain-layer **interface** that Use Cases depend on, with no implementation behind it yet.

```mermaid
graph TB
    subgraph Domain["Domain Layer (V1.0 — unchanged by AI arrival)"]
        UC["Use Cases<br/>(e.g., GetGoalRecommendationsUseCase)"]
        PORT["AIRecommendationPort<br/>(interface, Domain layer)"]
        UC -.depends on interface only.-> PORT
    end

    subgraph V1["V1.0 Implementation"]
        NULLIMPL["NullAIRecommendationAdapter<br/>(returns rule-based defaults,<br/>no AI, no network call)"]
    end

    subgraph V2["V2.0+ Implementation (future, swapped in)"]
        CLOUDIMPL["CloudFunctionAIAdapter<br/>(calls a Cloud Function backed by<br/>a hosted model)"]
        ONDEVICE["OnDeviceAIAdapter<br/>(TensorFlow Lite, optional)"]
    end

    subgraph DataPrep["Data Preparation (built in V1.0, used later)"]
        LOGS["Activity Logs<br/>(already collected per Database Design Doc)"]
        FEAT["Feature Extraction<br/>(built only when AI work begins)"]
    end

    PORT -.implemented by V1.-> NULLIMPL
    PORT -.implemented by V2+.-> CLOUDIMPL
    PORT -.implemented by V2+.-> ONDEVICE
    LOGS --> FEAT --> CLOUDIMPL
    FEAT --> ONDEVICE

    style V1 fill:#F5F5F5
    style V2 fill:#FFF8E7
```

**The key property this guarantees:** When AI Coach features are built in V2.0, the change is **swapping which class is bound to `AIRecommendationPort` in the DI graph** (per ADR-009) — a one-line provider override. No Use Case, Widget, or existing Repository changes. The "Null adapter" pattern means V1.0 already has the seam in place and tested, even though it does nothing AI-related yet.

**What V1.0 must do to make this true later:** Activity logging (every goal completion, habit log, prayer completion, etc., already written to Hive/Firestore per the Database Design Document) must retain enough structure — timestamps, categories, completion context — that a future feature-extraction step can be built **on top of** existing data, without needing a separate "AI data collection" effort retrofitted later.

---

### 2.11 Error Handling Architecture

```mermaid
flowchart TD
    A["Error Occurs"] --> B{"Category"}
    B -->|"Network"| C["Queue operation,<br/>retry with exponential backoff"]
    B -->|"Authentication"| D["Preserve local data,<br/>redirect to login on next online check"]
    B -->|"Data / Validation"| E["Surface field-level error,<br/>no data loss"]
    B -->|"Sync Conflict"| F["Apply resolution strategy<br/>(§2.7 / ADR-010)"]
    B -->|"Permission (OS-level)"| G["Graceful feature degradation,<br/>explain + offer Settings link"]
    B -->|"Storage (disk full / corrupt box)"| H["Attempt Hive box recovery,<br/>fallback to last good backup"]
    B -->|"Unknown / Fatal"| I["Log to Crashlytics,<br/>show generic recovery UI"]

    C --> J["Update sync-status indicator"]
    D --> J
    E --> J
    F --> J
    G --> J
    H --> J
    I --> J
    J --> K["User always has a clear next action —<br/>never a silent failure"]
```

This architecture maps directly onto the PRD's Error Handling Strategy section; this diagram is the structural implementation of that strategy's six error categories, showing how each is routed through the system rather than handled ad hoc per screen.

---

## 3. Best Practices

**Industry Best Practices**
- **Separation of concerns at every layer boundary** — applied throughout §2.2–2.4; the reason a bug in the Worship module's UI cannot silently corrupt KPI calculation logic.
- **Single source of truth per piece of state** — Hive locally (ADR-005/010), never duplicated/derived state computed in multiple places.
- **Fail loudly to logs, fail gracefully to users** — every error path in §2.11 logs internally while always giving the user a clear, non-technical next step.

**Flutter Best Practices**
- Widgets remain "dumb" — they read Notifier state and dispatch events; they contain no business logic, which is exactly why Use Cases (not Widgets) are the unit-tested layer.
- Const constructors and widget extraction are used throughout the Presentation layer to support the 60 FPS NFR — this is detailed further in the Design System Document, but is an architectural expectation, not just a style preference.

**Firebase Best Practices**
- Firestore Security Rules are the actual enforcement mechanism for shared-goal permissions (§2.9) — client-side checks are a UX convenience, never the security boundary.
- Real-time listeners are scoped narrowly (e.g., "goals shared with me," not "all of my partner's data") to control read costs and battery usage as the user base scales toward the 1M-user target.

**Clean Architecture Best Practices**
- The Domain layer's zero-Flutter-import rule (§2.2) is treated as a hard constraint, enforced in CI, not a guideline developers are trusted to remember.
- Repository interfaces are owned by the Domain layer and merely *implemented* by Data — this is what allows a future data source (e.g., Drift) to be added without the Domain layer knowing or caring.

**Security Best Practices**
- Authorization decisions (who can read/write what) are never made solely on-device (§2.9's permission enforcement point).
- Sensitive session data lives in encrypted local storage (§2.6), never in plain SharedPreferences.

**Scalability Best Practices**
- The module dependency DAG (§2.4) is what allows individual features to be developed, tested, and even deployed (via feature flags, future) independently as the team grows beyond one developer.
- Firestore document/collection shape avoids hot-partition patterns (detailed fully in the Database Design Document) to remain performant at the 1M-user target.

**Performance Best Practices**
- The UI never awaits a network call for a read or write it can serve locally (§2.5) — this is the single biggest structural lever behind the <2s startup / <1s dashboard NFRs.
- Real-time listeners are narrow and targeted (above) specifically to avoid unnecessary widget rebuilds and battery drain.

---

## 4. Design Decisions

### Decision 1: KPI Calculation Executes On-Device, Incrementally
**Reason:** Matches the offline-first principle (ADR-010) — Life Score must update instantly even with no connectivity, which rules out any design requiring a server round-trip to compute it.
**Alternatives Considered:** Cloud Function-based calculation triggered on every write (rejected: violates offline-first; adds latency and cost at scale); fully on-read calculation, recomputed from scratch each time the dashboard opens (rejected: too slow once years of history accumulate, violates <1s dashboard load NFR).
**Pros:** Instant updates; works fully offline; no Cloud Function cost scaling with user growth.
**Cons:** Calculation logic must be carefully kept correct and consistent across every write path that could affect a score (mitigated by the KPI Engine being its own well-tested module per §2.4, with all other modules writing through it rather than each implementing scoring logic themselves).
**Trade-offs:** Slightly more complex on-device logic in exchange for an instant, always-available Life Score.
**Long-Term Impact:** A future server-side recompute job (Cloud Function, currently deferred per ADR) can be added later purely as a periodic integrity check/correction mechanism, not as the primary calculation path — this is a non-breaking future addition.

### Decision 2: Sync Conflict Resolution is Per-Field Last-Write-Wins, With Named Exceptions
**Reason:** A blanket "last-write-wins" is simple and sufficient for the vast majority of fields (notes, completion percentage, study minutes), but is unacceptable for fields with relationship consequences (goal visibility/sharing, ownership/deletion).
**Alternatives Considered:** Full CRDT-based merge (rejected: significant engineering complexity disproportionate to this app's actual conflict frequency — most conflicts will be rare, since a single user or couple is the primary V1.0 audience, not large concurrent teams); always-manual conflict resolution for every field (rejected: would constantly interrupt users with merge prompts for trivial fields, contradicting the calm, non-stressful UX philosophy in the PRD).
**Pros:** Simple, predictable behavior for 95%+ of fields; safety net specifically where silent overwrites would matter emotionally (shared goals between partners).
**Cons:** Requires maintaining an explicit "high-stakes field" list per entity, which must be revisited as new shared data types are added in future versions.
**Trade-offs:** Engineering simplicity for most data, deliberate extra care for relationship-sensitive data.
**Long-Term Impact:** As Family Mode and Team Workspaces are added (future roadmap), the "high-stakes field" list will grow — this decision's pattern (not its specific field list) is what future modules should follow.

### Decision 3: Notifications Split Between Local Scheduling and Server-Driven Push
**Reason:** Detailed in §2.8 — deterministic, time-based notifications must work fully offline; cross-device notifications inherently require server visibility.
**Alternatives Considered:** Routing all notifications through FCM, including prayer/reminder times (rejected: would silently fail to notify users with no connectivity at prayer time — directly contradicts the offline-first principle for one of the app's most important use cases).
**Pros:** Prayer and reminder notifications are guaranteed to fire regardless of connectivity; partner notifications still work because they're inherently online-dependent events anyway.
**Cons:** Two notification code paths to maintain instead of one (mitigated by both ultimately rendering through the same OS notification tray and deep-link handler, per §2.8's diagram).
**Trade-offs:** Slight implementation duplication for a guarantee that matters more than the duplication costs.
**Long-Term Impact:** Future wearable/smartwatch notifications (roadmap) will need to decide, per notification type, which of these two paths they extend — this decision's categorization (deterministic vs. cross-device) is the lens to apply.

### Decision 4: Real-Time Firestore Listeners Are Scoped Narrowly, Not Global
**Reason:** A naive "listen to everything for this user" approach would scale poorly in cost and battery as the user base and per-user data volume grow toward the 1M-user, multi-year-history target.
**Alternatives Considered:** One global listener per user covering all collections (rejected: excessive reads, especially for data that rarely needs real-time behavior, like historical journal entries); pure polling instead of listeners (rejected: worse latency for the specific cases — shared goals — where near-real-time actually matters for the product experience).
**Pros:** Real-time behavior exactly where the product needs it (shared goals, partner comments); everything else syncs via the standard queued background path (§2.5) without an open listener connection.
**Cons:** Requires deliberate, per-collection judgment about whether real-time listening is justified — not a "just listen to everything" default.
**Trade-offs:** Slightly more setup per collection in exchange for materially better cost and battery scaling.
**Long-Term Impact:** As Team Workspaces and Community features are added, each new shared-data type will need this same judgment call applied explicitly — documented here as the standing pattern.

### Decision 5: The Sync Queue Is a Persisted Hive Box, Not an In-Memory Queue
**Reason:** An in-memory-only queue would silently lose pending writes if the app is killed (by the OS or the user) before a sync completes — unacceptable given offline-first is meant to guarantee no data loss.
**Alternatives Considered:** In-memory queue with periodic snapshotting (rejected: added complexity for marginal benefit over simply persisting every enqueue operation directly).
**Pros:** Pending writes survive app restarts, OS-initiated kills, and device reboots.
**Cons:** Slightly more I/O per write (negligible given Hive's performance profile, per ADR-005).
**Trade-offs:** None of real significance — this is a straightforward durability requirement.
**Long-Term Impact:** Any future data source added to the Repository layer (e.g., Drift) must route through this same persisted queue pattern to preserve the durability guarantee.

---

## 5. Edge Cases

| Edge Case | Handling Strategy |
|---|---|
| **Offline mode (extended, e.g., days)** | All reads/writes function normally against Hive; sync queue grows and persists (Decision 5); on reconnect, queue drains in enqueue order with retry/backoff per item. |
| **Network interruption mid-sync** | The in-flight write is not marked as synced until Firestore acknowledges; an interrupted push is retried automatically — no partial-write state is treated as "success." |
| **Multiple devices, same user** | Each device runs its own sync queue; Firestore real-time listeners (scoped per §2.4 Decision) propagate confirmed changes to all of a user's devices, not just the partner's. |
| **Sync conflicts** | Resolved per Decision 2 (§4) — last-write-wins by default, explicit flag for high-stakes fields. |
| **Duplicate actions (e.g., double-tap "complete goal")** | Use Cases are designed idempotently where the action is naturally idempotent (marking already-complete as complete is a no-op); UI additionally debounces rapid repeated taps at the Widget layer. |
| **Deleted user account** | Account deletion (per PRD's GDPR right-to-deletion) triggers a soft-delete flag immediately, full data purge after the documented 30-day grace period, including removal from any partner's `sharedWith` arrays so a deleted user's data does not linger visible to a former partner. |
| **Shared goal owner deletes the goal** | Partner's view of that goal is removed via the same real-time listener mechanism (§2.9); partner is not notified with alarming language — the goal simply disappears from their Shared Dashboard, consistent with the "never shame, never alarm" UX philosophy. |
| **Partner disconnects/unlinks the relationship** | All goals previously shared between the two are reverted to Private for their respective owners; historical comments are retained for the original commenter's own record but are no longer visible to the now-disconnected ex-partner. |
| **Notification delivery failure (FCM token stale/invalid)** | Detected on next send attempt; app silently re-registers a fresh FCM token on next app open; missed cross-device notifications are recoverable because the underlying state change (e.g., a comment) is still visible once the user opens the app and the Firestore listener catches up. |
| **Authentication token expiration while offline** | Per §2.6 — local functionality is entirely unaffected; only remote sync pauses until the token can silently refresh on reconnect. |
| **Clock skew between two devices** | Server-side Firestore timestamps (`server_ts`), not device-local clocks, are the authoritative timestamp used for conflict resolution (§2.7) — device clock drift cannot cause an incorrect resolution outcome. |
| **Firestore write quota/cost spike (abuse or bug)** | Sync queue implements client-side rate-limiting/batching for high-frequency writes (e.g., rapid water-log taps) before they ever reach Firestore, in addition to standard Firestore quota protections. |
| **App killed mid-sync** | Safe by construction per Decision 5 — the persisted queue resumes exactly where it left off on next launch; no special "recovery" code path is needed because there is no in-memory-only state to lose. |
| **Time zone change (travel) affecting prayer times** | Prayer Times API is re-queried when a significant location/timezone change is detected; until re-queried, the last-known cached prayer times remain in use rather than showing no data at all. |
| **Language switched mid-session with pending unsynced data** | Sync queue payloads store data, not display strings — a pending Arabic-locale write is unaffected by a later switch to English, since localization is a Presentation-layer concern only. |

---

## 6. Risks

| Category | Risk | Mitigation |
|---|---|---|
| **Technical** | The "high-stakes field" exception list (Decision 2) is forgotten when a new shared data type is added in a future feature, silently reintroducing a bad-conflict risk. | Document 9 (Testing Strategy) will include a mandatory test case template requiring every new shared-data feature to explicitly declare its conflict-resolution category before merge. |
| **Product** | Users perceive "saved locally, not yet synced" as the app being broken or having lost their data. | A persistent, calm, non-alarming sync-status indicator (per §2.11) is a required UI element, specified fully in the Design System Document. |
| **UX** | A sync conflict prompt (for high-stakes fields) appears at a confusing moment (e.g., mid-onboarding) and disrupts the calm, guilt-free tone the product is built around. | Conflict prompts are deferred to a non-intrusive in-app notification rather than a blocking modal, and are never shown during onboarding or immediately after a celebration moment. |
| **Security** | A bug in Firestore Security Rules could allow a partner to read more than the `sharedWith` goals they're entitled to. | Security Rules are unit-tested directly (via the Firebase Emulator Suite) as part of the Testing Strategy (Document 9), not just verified manually. |
| **Performance** | Overly broad real-time listeners are added carelessly as new features ship, gradually degrading battery/cost at scale despite Decision 4's intent. | Every new Firestore listener added to the codebase requires explicit justification recorded as a Design Decision in that feature's own documentation — listeners are an opt-in, reviewed pattern, not a default. |
| **Scalability** | Firestore cost grows non-linearly if document/collection design (finalized in Document 3) doesn't account for the access patterns described here. | Database Design Document must be reviewed specifically against the read/write patterns implied by §2.5–2.9 before being finalized. |

---

## 7. Future Considerations

| Future Feature | Architectural Readiness Established Here |
|---|---|
| **AI Coach** | The `AIRecommendationPort` interface (§2.10) is the seam — implementation swap only, no Domain/Presentation change. |
| **Family Mode** | The module dependency DAG (§2.4) already isolates `shared_goals` as a consumer module; extending sharing from one partner to a family group is an extension of the same `sharedWith` array pattern (§2.9) to support more than one UID, not a new architectural concept. |
| **Teams / Organizations** | Would introduce a new top-level "tenant" concept above the individual user — this is flagged here as **not yet architecturally resolved** and should be explicitly addressed when Team Workspaces (V3.0+) is scoped, rather than assumed to fall out naturally from the couples model. |
| **Web** | GoRouter's URL-based routing (ADR-004) and the Domain layer's complete independence from Flutter widgets (§2.2) mean the Domain and Data layers are reusable as-is; only the Presentation layer needs a web-specific implementation. |
| **Desktop** | Same reasoning as Web — Flutter's multi-platform rendering plus this layered architecture means Desktop is a Presentation-layer effort, not a full rebuild. |
| **Smartwatch** | Would likely consume a subset of the existing Repository layer through a lightweight companion app; the notification split (Decision 3) already establishes the "deterministic local vs. server-driven push" distinction a watch app would also need. |
| **Public API** | The Repository/Use Case boundary (§2.2) is a natural place to expose a future REST/GraphQL layer — Use Cases are already framework-agnostic application logic, which is what a public API would ultimately need to expose. |
| **Plugin Marketplace** | The Feature-First module boundary (§2.3, exposing only Entities/Repository Interface/Routes) is the template a future plugin contract would formalize — not yet a plugin *system*, but already shaped like one. |

---

## 8. Dependencies

**Depends on:**
- `00_DOCUMENTATION_STANDARDS.md` — structural template followed here.
- `01_ARCHITECTURE_DECISION_RECORD.md` — every flow and layer described here is a direct consequence of ADR-001 through ADR-010; this document does not re-justify those choices, only builds on them.

**Will be referenced by:**
- **Database Design Document (3)** — must implement the Firestore collection shapes and Security Rules implied by §2.6, §2.7, §2.9.
- **ERD (4)** — entity relationships must match the module boundaries defined in §2.3–2.4.
- **Design System Document (5)** — must design the sync-status indicator and conflict-prompt UI implied by §2.11 and the Risks section.
- **Navigation Architecture (6)** — route guards must implement the authentication gating described in §2.6; deep links must resolve the notification payloads described in §2.8.
- **State Management Document (7)** — provider structure must implement the Notifier/Use Case wiring shown in §2.2 and §2.5.
- **Folder Structure (8)** — must give physical form to the module boundaries in §2.3–2.4.
- **Testing Strategy (9)** — must test the Security Rules, conflict resolution, and DAG-enforcement lint rule referenced in §2.4, §2.9, and the Risks section.
- **Software Requirements Specification** — will reference this document's flows directly rather than redefining them.

---

## 9. Review Checklist

```
☑ Complete
☑ Consistent with PRD
☑ Consistent with prior architecture documents (ADR)
☑ Scalable
☑ Secure
☑ Offline-first compliant
☑ Firebase compatible
☑ Flutter best practices followed
☑ Ready for implementation
```

---

## 10. Approval Status

**Status:** Ready for Review

**New Terms Introduced:** `Sync Queue`, `High-Stakes Field`, `AIRecommendationPort`, `Null Adapter` — flagged for addition to the PRD Glossary upon approval.

---

**Next Document in Sequence:** Database Design Document (Document 3 of 10)

*This document is referenced, not repeated, by all subsequent technical documents.*
