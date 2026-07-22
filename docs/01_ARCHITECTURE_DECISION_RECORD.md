# Himmah (هِمّة) — Architecture Decision Record (ADR)

**Document Version:** 1.1
**Status:** Draft for Approval
**Last Updated:** July 3, 2026
**Part of:** Phase 1 — Architecture & Product Design (Document 1 of 10)
**References:** PRODUCT_REQUIREMENTS_DOCUMENT.md

---

## Purpose of This Document

This ADR records every foundational technical decision for Himmah, in the order they were made and the reasoning behind them. Each entry follows a consistent structure: **Context → Decision → Why Chosen → Alternatives Considered → Pros → Cons → Long-Term Impact.**

This document exists so that:
- Future contributors (including a future version of the founder) understand *why* the codebase looks the way it does, not just *how*.
- No decision needs to be re-debated from scratch later — only revisited if its stated context changes.
- The SRS and all subsequent technical documents can reference these decisions rather than re-justifying them.

**Status definitions used throughout:**
- `Accepted` — Decision is final for V1.0 and actively shapes the architecture.
- `Deferred` — Considered, intentionally not decided now, with a documented trigger condition for revisiting.

---

## Table of Contents

1. [ADR-001: Flutter as the Cross-Platform Framework](#adr-001)
2. [ADR-002: Firebase as the Backend Platform](#adr-002)
3. [ADR-003: Riverpod for State Management](#adr-003)
4. [ADR-004: GoRouter for Navigation](#adr-004)
5. [ADR-005: Hive for Local/Offline Storage](#adr-005)
6. [ADR-006: Clean Architecture](#adr-006)
7. [ADR-007: Feature-First Folder Structure](#adr-007)
8. [ADR-008: Repository Pattern](#adr-008)
9. [ADR-009: Dependency Injection Strategy](#adr-009)
10. [ADR-010: Offline-First Strategy](#adr-010)
11. [Cross-Cutting Consequences Matrix](#cross-cutting)
12. [Decisions Deferred to Future Versions](#deferred)
13. [Revision History](#revision-history)

---

<a id="adr-001"></a>
## ADR-001: Flutter as the Cross-Platform Application Framework

**Status:** Accepted

### Context

Himmah must ship on iOS and Android from a single team (initially one developer, AI-assisted), with a stated roadmap to expand to Web, Windows, and macOS without a rewrite. The team has no budget for separate native iOS/Android teams. The UI requirements are visually demanding (custom charts, KPI gauges, celebration animations, full RTL support) rather than simple form-based screens.

### Decision

Build Himmah as a single Flutter codebase targeting Android 10+ and iOS 16+, using the latest stable Flutter SDK and Material 3 as the design foundation (heavily customized — see Design System Document).

### Why Chosen

- Single codebase covers both launch platforms and the future Web/Desktop roadmap without architectural rewrite.
- Dart compiles to native ARM code (AOT), giving genuinely native-level performance — important for the 60 FPS / sub-2-second startup NFRs.
- Mature, first-class RTL support — critical since Arabic is the primary language, not an afterthought.
- Rich first-party and community widget/animation ecosystem (fl_chart, lottie, etc.) fits the premium, animation-rich design vision.
- Backed by Google, with long-term institutional investment and a large global + MENA developer community (matters for future hiring).
- Excellent fit for AI-assisted development: Flutter/Dart is heavily represented in AI coding-assistant training and tooling, which materially affects the AI-assisted timeline estimated in the project sizing.

### Alternatives Considered

| Option | Why Rejected |
|---|---|
| React Native | JS bridge overhead affects performance consistency; RTL support historically less mature/more bug-prone; native module fragmentation increases integration risk |
| Native iOS + Android (Swift/Kotlin) | Doubles implementation work; infeasible for a solo/AI-assisted team; no code sharing; ruled out on cost and timeline alone |
| Kotlin Multiplatform Mobile (KMM) / Compose Multiplatform | UI-sharing story across iOS is less mature than Flutter's at present; smaller ecosystem and AI-tooling familiarity |
| .NET MAUI | Weaker ecosystem for custom animation/chart-heavy UI; less aligned with the premium visual bar the design vision requires |

### Pros

- True single codebase for iOS, Android, and future Web/Desktop.
- Native-level rendering performance via Skia/Impeller.
- Deep customization control needed to avoid a "generic Material app" look (explicit PRD design requirement).
- Strong RTL and localization primitives.
- Large package ecosystem for charts, animations, and Firebase integration (FlutterFire).

### Cons

- Larger app binary size than fully native apps.
- Some platform-specific edge cases (certain biometric APIs, specific OS-level integrations) require plugins or native channel code.
- Achieving a truly "native-feeling" iOS experience requires deliberate design discipline — Flutter does not give this for free.
- Smaller long-term hiring pool than JavaScript or Swift/Kotlin, if the team grows significantly later.

### Long-Term Impact

This is the single most foundational decision in the project — every other architectural choice is filtered through "does this work well in Flutter." It directly enables the Phase 3 roadmap (Web, Windows, macOS) to be a code-reuse exercise rather than a rewrite, which is explicitly required by the PRD's scalability principles. Reversing this decision later would mean rebuilding the application from zero.

---

<a id="adr-002"></a>
## ADR-002: Firebase as the Backend Platform

**Status:** Accepted

### Context

Himmah needs authentication, a database capable of real-time multi-device and partner-to-partner sync, file storage, push notifications, crash reporting, and remote configuration — built and operated by a solo founder with no dedicated backend/DevOps engineer, starting on a near-zero budget, while still being architected to plausibly scale to 1,000,000+ users.

### Decision

Adopt the Firebase suite for V1.0: **Authentication, Cloud Firestore, Storage, Cloud Messaging (FCM), Analytics, and Crashlytics**, with Remote Config for feature flagging. **Cloud Functions** and **App Check** are explicitly deferred (see Deferred Decisions) until justified by real usage.

### Why Chosen

- Firestore's native offline persistence and real-time listeners map almost directly onto the two hardest requirements in the PRD: offline-first behavior and real-time partner/shared-goal updates — without building a custom sync server.
- FlutterFire is officially maintained by Google/the Flutter team, minimizing integration risk.
- The free Spark tier comfortably covers Phase 4 (personal validation) and the closed beta phase at effectively zero cost, matching the budget-constrained roadmap.
- Firestore Security Rules provide declarative, server-enforced authorization without writing and hosting a custom auth/authorization service — directly serving the Privacy & Security model (partners can only read explicitly shared goals).
- Automatic horizontal scaling addresses the long-term 1M+ user target without requiring a re-architecture at launch.

### Alternatives Considered

| Option | Why Rejected (for now) |
|---|---|
| Supabase (Postgres + Realtime) | Stronger for genuinely relational queries (which would help the KPI engine), but its offline-first mobile sync story is materially weaker than Firestore's — would require building more custom sync logic ourselves, which the team cannot absorb at this stage |
| AWS Amplify | More powerful and flexible, but with a steeper operational learning curve disproportionate to current scale and team size |
| Fully custom backend (Node/NestJS + PostgreSQL, self-hosted) | Maximum control and ideal for KPI relational aggregation, but means building auth, sync, conflict resolution, hosting, and scaling entirely from scratch — infeasible within the stated solo/AI-assisted timeline |
| Self-hosted Parse Server | Smaller community, more ongoing maintenance burden, less mature offline SDK support |

### Pros

- Fastest realistic path to a working offline-aware, multi-device, partner-syncing backend for a solo team.
- Tight native integration with FCM for the extensive notification system the PRD requires.
- Crashlytics and Analytics integrated with zero extra infrastructure.
- Generous free tier removes early-stage cost risk entirely.
- Scales automatically with usage, without manual server provisioning.

### Cons

- Firestore's NoSQL document model makes complex relational aggregation (e.g., cross-category KPI joins) harder than it would be in SQL — mitigated architecturally by precomputing KPI documents on write rather than performing complex joins on read (detailed in the KPI Engine architecture and Database Design Document).
- Vendor lock-in to Google Cloud; migrating away later would be a substantial undertaking.
- Cost can grow non-linearly at very large scale (1M+ users) if read/write patterns aren't deliberately optimized — requires ongoing cost monitoring as a standing engineering practice.
- Firestore has no native full-text search and limited compound-query support, which will eventually require a dedicated search solution (e.g., Algolia) if/when goal search needs grow beyond simple filtering.

### Long-Term Impact

This decision shapes the entire data layer: the ERD, the Database Design Document's collection structure, and the Sync Flow in the System Architecture Document all exist as direct consequences of choosing Firestore. It is the second most expensive decision to reverse after the choice of Flutter itself, and it is the primary reason the offline-first strategy (ADR-010) is achievable without a custom sync engine.

---

<a id="adr-003"></a>
## ADR-003: Riverpod for State Management

**Status:** Accepted

### Context

The application has 15+ largely independent feature modules, each needing local state, plus genuinely global state (auth session, locale/RTL, theme, connectivity, sync status) that many screens depend on simultaneously. The architecture must be testable in isolation (≥80% unit coverage target) and must support Clean Architecture's dependency-inversion requirements without introducing a second, separate DI framework.

### Decision

Use Riverpod, with code generation (`riverpod_generator`), as the single state-management **and** dependency-injection mechanism throughout the app.

### Why Chosen

- Compile-time-safe provider resolution eliminates an entire class of runtime "provider not found" errors common with the older Provider package.
- Doubles as a dependency-injection container, satisfying the SOLID/DI requirement from the PRD with one tool instead of two (see ADR-009).
- `AsyncNotifier` maps naturally onto repository calls that return Futures/Streams from Firestore and Hive.
- Enables fine-grained, scoped rebuilds — important for a dashboard where six independent KPI widgets update at different times without unnecessarily re-rendering the whole screen (directly serves the <1 second dashboard load NFR).
- Strong, well-documented testing story: providers can be overridden with fakes/mocks in a single line for unit and widget tests.

### Alternatives Considered

| Option | Why Rejected |
|---|---|
| Provider (predecessor package) | Less type-safe; significantly more boilerplate for complex async state and DI ergonomics at this app's scale |
| Bloc/Cubit | Enterprise-proven and excellent separation of concerns, but materially more boilerplate (separate event classes) across 15+ largely CRUD-driven modules; marginal benefit doesn't justify the added verbosity here |
| GetX | Faster to write short-term, but weaker testability and tighter coupling are widely considered an anti-pattern for "production-grade" Flutter apps at this scale — explicitly inconsistent with the project's stated quality bar |
| `setState`/`InheritedWidget` only | Insufficient for an app of this complexity; would not scale past a handful of screens |

### Pros

- One tool serves both state management and dependency injection.
- Excellent developer tooling (Riverpod Inspector) for debugging state across a large app.
- Scoped providers directly support the performance NFRs.
- Strong test-override ergonomics support the testing strategy's coverage targets.

### Cons

- Code generation adds a `build_runner` step to the development loop, slightly slowing iteration compared to no-codegen alternatives.
- Steeper learning curve than `setState` for any future junior developer joining the project.
- Smaller advanced-pattern ecosystem than Bloc for some highly specialized use cases (not expected to matter for this app's needs).

### Long-Term Impact

Riverpod becomes the connective tissue of the entire application — every feature's state, every cross-cutting concern (auth, locale, sync status), and the entire dependency graph (ADR-009) is expressed as providers. This is a high-commitment decision: migrating away later would touch nearly every file in the codebase, but it is consistent with — and was explicitly requested in — the original PRD.

---

<a id="adr-004"></a>
## ADR-004: GoRouter for Navigation

**Status:** Accepted

### Context

The PRD specifies a 5-tab bottom navigation structure with independent nested stacks per tab, modal flows (goal detail, partner invite), auth-gated route guards, and a stated future requirement for a Web platform — which demands real, shareable URLs rather than an imperative navigation stack.

### Decision

Use GoRouter as the sole navigation solution, implementing the bottom-tab structure via `StatefulShellRoute` to preserve each tab's navigation stack independently.

### Why Chosen

- Maintained directly by the Flutter team, minimizing long-term abandonment/breaking-change risk relative to third-party routers.
- Declarative, URL-based routing is a hard prerequisite for the Phase 3 Web platform roadmap — Navigator 1.0's imperative push/pop model does not translate to web URLs at all, and retrofitting it later would be a significant rewrite.
- Built-in `redirect` logic cleanly implements auth-gated route guards (e.g., redirect to login if unauthenticated).
- `StatefulShellRoute` directly solves the requirement that each bottom-nav tab (Dashboard, Goals, Journal, Analytics, Profile) maintains its own independent navigation history.
- Native deep-linking support enables notification taps to open a specific goal/prayer/comment screen directly — required by the Notification System specification.

### Alternatives Considered

| Option | Why Rejected |
|---|---|
| Navigator 2.0 (raw, no router package) | Far too low-level for an app with ~58 routed pages; would mean re-implementing what GoRouter already provides out of the box |
| auto_route | A credible, also-good alternative; GoRouter was preferred for its official first-party support and longevity guarantee, and was the explicit choice already specified in the original PRD |
| Navigator 1.0 (imperative only) | No URL support (blocks the Web roadmap), no native deep-link or route-guard support |

### Pros

- Official, long-term-supported package.
- Web-ready URL structure from day one.
- Native route guards for authentication.
- Native nested/shell navigation for the bottom-tab structure.
- Strong deep-linking support for notification-driven navigation.

### Cons

- `StatefulShellRoute`'s API has had breaking changes across past Flutter versions, requiring deliberate version pinning and careful upgrade testing.
- Less flexible than a fully custom Navigator 2.0 implementation for highly exotic, non-standard transition animations — an acceptable trade-off given the app's transition needs are rich but not exotic.

### Long-Term Impact

The route tree defined under GoRouter becomes the literal map of the entire application (formalized fully in the Navigation Architecture document). Getting this structure right now avoids a costly route-refactor later, and is the direct enabler of the Phase 3 Web platform expansion without a routing rewrite.

---

<a id="adr-005"></a>
## ADR-005: Hive for Local/Offline Storage

**Status:** Accepted

### Context

Offline-first is the single most emphasized non-functional requirement in the PRD. The app must remain fully responsive with years of historical data, support encrypted local storage, and integrate naturally with Riverpod's reactive model so the UI updates instantly on local writes — before any cloud sync occurs.

### Decision

Use Hive (via `hive_flutter`) as the primary local persistence layer for all domain data, with TypeAdapters for every domain entity. Firestore's own offline cache is used purely as a sync-transport mechanism, not as the source of truth the UI reads from.

### Why Chosen

- Pure-Dart key-value store with no native platform build dependencies, unlike `sqflite`, which wraps native SQLite and introduces platform-specific build complexity.
- Consistently fast for the app's actual access pattern — direct key/id lookups and small filtered scans (e.g., "today's habits," "this goal's history") rather than complex relational joins.
- Built-in AES-256 encrypted box support directly satisfies the NFR requiring an encrypted local database, with no additional library needed.
- Lazy box loading keeps memory usage low even as users accumulate years of history, directly supporting the "responsive with years of historical data" NFR.
- Reactive box listeners pair naturally with Riverpod streams (ADR-003), enabling instant UI updates on local writes.

### Alternatives Considered

| Option | Why Not Chosen (for now) |
|---|---|
| SQLite via Drift | Genuinely superior for complex relational queries (joins, multi-table filters) — explicitly reserved as a likely future addition specifically for the KPI Engine's historical trend analytics (see Database Design Document), but introduces more upfront setup complexity (codegen, schema migrations) than the mostly document-shaped data (goals, logs) needs at launch |
| Isar | Faster in some benchmarks and has closer-to-database query capabilities; a strong alternative, but had a smaller community/longevity track record and less mature Flutter-web support at the time of this decision — Hive's stability and simplicity were favored to minimize operational risk for a solo/AI-assisted team |
| `shared_preferences` only | Adequate only for trivial flags/settings (and is in fact still used alongside Hive for exactly that) — wholly insufficient for structured, high-volume domain data |
| `sqflite` (raw, no ORM) | More boilerplate than Drift with none of Drift's compile-time safety; rejected in favor of "Hive now, Drift later if needed" |

### Pros

- No native build complications (pure Dart).
- Fast for the app's dominant access patterns.
- Built-in encryption satisfies a security NFR directly.
- Reactive listeners integrate cleanly with the chosen state-management approach.
- Simple mental model: boxes behave like typed collections.

### Cons

- Weaker than a real database for complex relational queries or joins — mitigated by computing KPI aggregates incrementally on write rather than via complex read-time queries (detailed in the KPI Engine architecture).
- No built-in full-text search.
- Requires disciplined manual schema versioning as TypeAdapters evolve over the app's lifetime.

### Long-Term Impact

Every offline-capable domain entity is modeled twice — once as a Hive object, once as a Firestore DTO — mapped through the Repository layer (ADR-008). This dual-model shape becomes a recurring, formalized pattern across the entire codebase (see Database Design Document). If KPI analytics outgrow Hive's query capabilities in later years, Drift can be introduced specifically for the analytics cache without disrupting the rest of the app — this escape hatch is intentional and documented, not accidental.

---

<a id="adr-006"></a>
## ADR-006: Clean Architecture

**Status:** Accepted

### Context

The PRD explicitly mandates Clean Architecture, SOLID principles, and long-term maintainability, anticipating eventual team growth beyond a solo founder. The domain itself is genuinely complex in places — a six-category weighted KPI scoring engine, goal recurrence/streak calendar logic, and offline/online sync conflict resolution — all of which benefit from being isolated, named, and independently testable.

### Decision

Implement a strict three-layer architecture within every feature module: **Presentation** (Widgets + Riverpod providers) → **Domain** (Entities + Use Cases + Repository interfaces) → **Data** (Models/DTOs + Data Sources + Repository implementations).

### Why Chosen

- Decouples business rules (KPI formulas, streak logic, recurrence calculations) from both the UI and from Firebase/Hive specifics — critical because data sources are explicitly expected to evolve (Hive ↔ Firestore ↔ possible future Drift, per ADR-005) without business logic needing to change.
- Enables the KPI engine's scoring formulas to be pure, isolated functions that can be unit-tested exhaustively without spinning up Firebase or widget test harnesses.
- Creates clear ownership boundaries that directly support the PRD's explicit goal of onboarding future developers without requiring full-stack context on day one.

### Alternatives Considered

| Option | Why Rejected |
|---|---|
| MVVM only (no domain layer) | Faster to write initially and common in smaller Flutter apps, but blurs business logic directly into ViewModels/Notifiers — an acceptable risk for simple CRUD apps, but a poor fit for Himmah's genuinely non-trivial domain logic (weighted KPI engine, recurrence calendars, conflict resolution) |
| MVC | Poor structural fit for Flutter's reactive widget-tree paradigm |
| No formal architecture (pragmatic/ad-hoc) | Fastest in the very short term, but explicitly rejected by the project's own stated "production-grade" and "enterprise-grade" requirements |

### Pros

- Business logic is testable in complete isolation from Flutter/Firebase.
- Clear, learnable boundaries ease future onboarding.
- Swapping or adding a data source later (e.g., introducing Drift) only touches the Data layer — Domain and Presentation remain untouched.
- Directly fulfills an explicit instruction from the founder acting as CTO.

### Cons

- More files per feature: a single "mark habit complete" action touches a Widget, a Provider, a Use Case, a Repository interface, and a Repository implementation — five to six files instead of one or two in a simpler architecture.
- Steeper ramp-up time for any future contractor unfamiliar with the pattern.
- Real risk of over-engineering trivial features — mitigated by a documented "thin use case" convention for simple CRUD operations, defined precisely in the SRS.

### Long-Term Impact

This is the architectural backbone every other document in this set refers back to. It is the direct reason the project's estimated size (~135,000 lines of code, ~124 use cases, ~20 repositories) is larger than a quick-and-dirty equivalent app would require — a deliberate, informed trade of more code now for testability and maintainability later, consistent with the project's stated multi-year ambition.

---

<a id="adr-007"></a>
## ADR-007: Feature-First Folder Structure

**Status:** Accepted

### Context

The app comprises roughly 15 distinct feature modules of meaningfully different size and complexity — the Worship module alone is large, while the Journal module is comparatively small. The PRD explicitly requires that future features (Family Mode, AI Coach, Community Mode) be addable without touching unrelated existing code.

### Decision

Organize the codebase **Feature-First** at the top level (one folder per feature: `goals`, `habits`, `worship`, `learning`, `health`, `journal`, `kpi`, `shared_goals`, `gamification`, `notifications`, `auth`, `profile`, etc.), with the Clean Architecture layers (ADR-006) nested **inside** each feature folder.

### Why Chosen

- Directly matches the PRD's own future-proofing language: "modular architecture allows new features without affecting existing code."
- Makes it trivial to reason about "everything related to Prayer Tracking" as a single folder, rather than scattered across three disconnected global `/presentation`, `/domain`, `/data` trees.
- Scales naturally to future team growth — a future developer could plausibly "own" the Health module without needing to touch Worship code at all.
- Forms a natural unit for the eventual plugin/module system described in the PRD's Future Expansion section.

### Alternatives Considered

| Option | Why Rejected |
|---|---|
| Layer-First (global `/presentation`, `/domain`, `/data` at the app root, with features nested inside each) | More traditional textbook Clean Architecture presentation, but becomes unwieldy at 15+ features — finding everything related to one feature requires jumping across three disconnected top-level trees. Explicitly less aligned with the PRD's modularity goals |
| Flat structure (no feature or layer separation) | Rejected outright; directly contradicts the stated enterprise-grade goal |

### Pros

- High cohesion within each feature, low coupling between features.
- Easier parallel development across features.
- Clear ownership boundaries for any future team growth.
- Natural fit for the long-term plugin-architecture ambition.

### Cons

- Genuine cross-feature dependencies exist (for example, a "Goal" entity is referenced by both the Goals module and the Shared Goals module) and require a deliberate `core`/`shared` layer to avoid duplication or circular imports between features — this is formalized precisely in the Folder Structure document (Document 8).

### Long-Term Impact

This decision becomes the literal directory layout of the entire codebase. Every one of the ~82 screens and ~110 reusable widgets will physically live inside its owning feature folder — making this architectural choice visible in every file path in the project.

---

<a id="adr-008"></a>
## ADR-008: Repository Pattern

**Status:** Accepted

### Context

The Domain layer's Use Cases must remain ignorant of *where* data actually comes from — Hive locally, Firestore remotely, or external APIs (prayer times, Quran data) — especially given that the same logical operation (e.g., "get today's goals") must transparently work whether resolved instantly from local cache or via a background remote sync.

### Decision

Define one Repository interface per aggregate root (Goal, Habit, Prayer, Journal Entry, etc.) in the Domain layer. Implement each in the Data layer by composing a Local Data Source (Hive) and a Remote Data Source (Firestore), with the Repository implementation itself owning the offline-first merge and sync logic.

### Why Chosen

- This is the precise seam where the offline-first strategy (ADR-010) is actually implemented: Use Cases simply call `goalRepository.getTodayGoals()` and never know or care whether that resolved from Hive instantly or triggered a background Firestore sync.
- Centralizes sync and conflict-resolution logic into roughly 20 well-defined, individually testable classes rather than scattering it ad hoc throughout the app.
- A standard, well-understood pattern that pairs naturally with the Clean Architecture commitment already made in ADR-006.

### Alternatives Considered

| Option | Why Rejected |
|---|---|
| Direct Firestore/Hive calls from Use Cases or Providers | Faster to write initially, but spreads sync logic throughout the app, makes unit testing require real Firebase/Hive instances, and directly violates the Clean Architecture boundary already committed to |
| A single monolithic "DataManager" god-class instead of per-entity repositories | Rejected for poor separation of concerns and the resulting difficulty of testing or mocking individual entity behavior in isolation |

### Pros

- Centralizes and standardizes all offline/online merge logic in one place per entity.
- Trivially mockable in unit tests, directly supporting the ≥80% test coverage NFR.
- Clean seam for adding a future third data source later (e.g., a custom backend, per ADR-002's documented exit path) without touching Domain or Presentation code at all.

### Cons

- Adds an interface-plus-implementation pair (two files) per entity, contributing meaningfully to the overall codebase size estimate.
- Can feel like unnecessary ceremony for very simple, rarely-changing data (e.g., app configuration) — accepted as a worthwhile trade-off for consistency across the codebase.

### Long-Term Impact

The roughly 20 repositories this pattern produces become the definitive list of "everything the app can fetch or persist." This list is the direct input to both the Database Design Document and the ERD, and the sync conflict-resolution strategy outlined in ADR-002 and ADR-010 lives almost entirely inside these classes.

---

<a id="adr-009"></a>
## ADR-009: Dependency Injection Strategy

**Status:** Accepted

### Context

The architecture needs dependency injection both for testability (swapping real repositories for fakes/mocks in tests) and for wiring Use Cases to Repositories to Data Sources without tight coupling — consistent with the Dependency Inversion Principle the PRD explicitly mandates.

### Decision

Use Riverpod itself (already adopted in ADR-003) as the sole dependency-injection mechanism. Every Repository, Use Case, and Service is exposed as a Riverpod Provider. Constructor injection is used throughout, with Providers supplying constructor dependencies.

### Why Chosen

- Avoids running two competing DI mechanisms (Riverpod for state, plus a separate DI tool) which would create genuine confusion about "where does this dependency actually come from" throughout the codebase.
- Riverpod's `ProviderScope` override mechanism is one of the cleanest testing-DI patterns available in Flutter today — a test can override a single provider (for example, `goalRepositoryProvider`) with one line of code, without disturbing anything else.
- Directly consistent with the state-management decision already made in ADR-003, rather than introducing a second framework.

### Alternatives Considered

| Option | Why Rejected |
|---|---|
| `get_it` (service locator) | Popular and simple, but a runtime service locator rather than a compile-time-checked DI mechanism; running it alongside Riverpod for state would mean maintaining two different mental models for dependency resolution in the same codebase |
| `injectable` (code-gen DI on top of `get_it`) | Powerful, but adds a second code-generation step on top of Riverpod's own, for largely duplicate benefit |
| Manual constructor passing (no DI framework at all) | Too much boilerplate threading dependencies manually through the widget tree at this app's scale (~20 repositories × ~124 use cases) |

### Pros

- A single mental model covers both state management and dependency injection.
- Excellent, well-documented test-overridability.
- Compile-time safety via `riverpod_generator`.
- No additional package or learning curve beyond what ADR-003 already commits to.

### Cons

- Less "architecturally pure" separation between "DI container" and "state management" concerns than some textbook diagrams suggest, since a single Provider is doing double duty — an accepted, pragmatic trade-off that is common in modern Flutter Clean Architecture implementations.

### Long-Term Impact

Every Use Case and Repository in the system will have a corresponding `@riverpod` provider definition. This wiring is the connective glue documented fully in the State Management Document (Document 7) and is foundational to how the Testing Strategy (Document 9) approaches mocking and isolation.

---

<a id="adr-010"></a>
## ADR-010: Offline-First Strategy

**Status:** Accepted

### Context

This formalizes the single most repeatedly emphasized requirement across the entire PRD: *"The application must work perfectly without an internet connection."* ADR-002 and ADR-005 cover the specific tools (Firebase, Hive); this entry formalizes the strategic approach that ties them together.

### Decision

**Local Hive storage is the single source of truth for everything the UI renders.** All reads happen from Hive. All writes go to Hive first — optimistically and instantly — and are then queued for background synchronization to Firestore. Firestore is treated purely as a sync, backup, and multi-device/multi-partner relay layer, never as the live data source the UI directly depends on for rendering.

### Why Chosen

- Guarantees the PRD's performance NFRs (sub-2-second startup, sub-1-second dashboard load) are achievable regardless of network conditions, because the UI never waits on a network round-trip to render.
- Guarantees zero functional loss while offline — the single most repeated, non-negotiable requirement in the entire product brief.
- Matches the founder's own described real-world usage pattern: worship and habit tracking happening throughout the day, often in places with unreliable connectivity (mosque, gym, travel).

### Alternatives Considered

| Option | Why Rejected |
|---|---|
| "Online-first with offline fallback" (read from Firestore when online, fall back to its local cache only when offline) | This is effectively Firestore's own default behavior, but it ties UI responsiveness to network state — risking inconsistent performance precisely when consistency matters most. This is the core reason ADR-005 chose Hive as the *primary* store, not merely relying on Firestore's built-in offline cache |
| A fully custom sync engine (raw REST APIs + a hand-built sync queue, no Firebase offline features used at all) | Offers maximum control, but reinvents a substantial, well-solved problem; explicitly infeasible within the solo/AI-assisted timeline established in the project estimate |

### Pros

- Consistent, predictable performance regardless of connectivity — the UI never shows a loading spinner for local reads.
- A natural fit for a "personal life operating system" used throughout the day, in varied locations and connectivity conditions.
- Removes network reliability as a variable in the app's perceived quality.

### Cons

- Requires careful, explicit sync-status UI so the user trusts that "saved locally" will eventually reach the cloud and the partner's device — this is addressed directly in the System Architecture Document's Sync Flow and Error Handling Architecture.
- Conflict resolution becomes a first-class, deliberately engineered concern rather than something Firestore handles invisibly.
- Shared-goal updates to a partner's device are not instantaneous in the way a pure online-first model would be — an accepted trade-off, communicated transparently via sync-status indicators per the Notification System specification.

### Long-Term Impact

This decision shapes nearly every document that follows it: the Database Design Document's dual local/remote schema, the System Architecture's Sync Flow diagram, and the Error Handling Architecture's "queued vs. failed" states all exist specifically because of this choice. It is the most expensive decision to reverse, and the one most directly tied to the product's core value proposition — an application that is genuinely, reliably usable anywhere, anytime.

---

<a id="cross-cutting"></a>
## Cross-Cutting Consequences Matrix

These ten decisions are not independent — they were chosen as a mutually reinforcing set. This matrix makes those reinforcements explicit, so that revisiting any one decision in isolation can be checked against what else depends on it.

| Decision | Directly Enables | Would Be Disrupted By Reversing |
|---|---|---|
| ADR-001 Flutter | Single codebase for all current and future platforms | Every other decision; full rewrite |
| ADR-002 Firebase | Real-time sync, auth, notifications with no custom server | ADR-010 (offline strategy loses its sync transport); Database Design Document |
| ADR-003 Riverpod | State management + DI in one tool; testability | ADR-009 (DI strategy collapses); most Presentation-layer code |
| ADR-004 GoRouter | Web-ready navigation; auth guards; deep linking | Phase 3 Web roadmap; Notification deep-link flows |
| ADR-005 Hive | Fast, encrypted, offline-capable local storage | ADR-010 (no offline-first source of truth); Database Design Document |
| ADR-006 Clean Architecture | Testable, swappable business logic | ADR-007, ADR-008 (both depend on this layering existing) |
| ADR-007 Feature-First | Modular, team-scalable codebase | Folder Structure Document; future plugin architecture |
| ADR-008 Repository Pattern | The seam where offline/online merging happens | ADR-010 (no centralized place to implement sync); testability |
| ADR-009 Dependency Injection | Testable, swappable dependencies app-wide | Testing Strategy's mocking approach |
| ADR-010 Offline-First | The product's core value proposition | The entire premise of the application as described in the PRD |

**Reading this matrix:** ADR-010 (Offline-First) is the decision everything else ultimately serves. ADR-002 and ADR-005 are its tools; ADR-006 and ADR-008 are how its complexity is kept manageable; ADR-001, ADR-003, ADR-004, ADR-007, and ADR-009 are the platform and structural choices that make building all of it sustainable for a solo, AI-assisted team.

---

<a id="deferred"></a>
## Decisions Deferred to Future Versions

These were considered during this architecture phase but deliberately not decided now. Each has a documented trigger condition for when it should be revisited.

| Deferred Decision | Reason for Deferral | Revisit When... |
|---|---|---|
| **Drift (SQLite) for analytics cache** | Hive is sufficient for V1.0 access patterns; Drift's relational power isn't yet needed | KPI historical trend queries become too slow or complex for incremental Hive-based aggregation (likely Year 2+) |
| **Cloud Functions** | Most V1.0 logic can run client-side or via simple Firestore triggers configured later; avoiding Functions now keeps cold-start complexity and cost monitoring out of the critical path | Server-side scheduled jobs (report generation, streak maintenance) are needed at the scale described in Milestone 6/8 of the project roadmap |
| **App Check** | Adds setup overhead with limited benefit before the app has real public traffic to protect against abuse | Public beta or App Store launch approaches (Phase 5/6 of the roadmap) |
| **Full-text search (e.g., Algolia)** | Firestore's basic filtering is sufficient for V1.0's goal/journal search needs | Users report search limitations, or content volume per user grows large enough that simple filtering feels slow |
| **Custom backend migration off Firebase** | No current justification; Firebase comfortably serves the stated 5-year, 1M-user target | Cost modeling at real scale (Year 3+) shows Firebase pricing becoming less favorable than a custom alternative |
| **Two-Factor Authentication** | Not required for V1.0's personal-validation and closed-beta phases | Public launch, or if account-security incidents suggest the need |

---

<a id="revision-history"></a>
## Revision History

| Version | Date | Changes | Author |
|---|---|---|---|
| 1.0 | June 28, 2026 | Initial ADR covering all 10 foundational architecture decisions (as NIYAH) | Claude AI with Founder/CTO input |
| 1.1 | July 3, 2026 | Project rebrand: NIYAH → Himmah (هِمّة). Naming/branding only — no decision content changed. | Claude AI per Founder directive |

---

**Next Document in Sequence:** System Architecture Document (Document 2 of 10)

*This document is referenced, not repeated, by the SRS and all subsequent technical documents. Any change to a decision recorded here requires a new ADR entry (e.g., ADR-011) rather than editing history — the trail of *why* matters as much as the current state.*
