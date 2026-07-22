# Himmah (هِمّة) — Database Architecture

**Document Version:** 1.0
**Status:** Ready for Review
**Last Updated:** July 3, 2026
**Type:** Implementation-phase engineering design (follows `00_DOCUMENTATION_STANDARDS.md`).
**Repository location:** `docs/DATABASE_ARCHITECTURE.md`

---

## 1. Executive Summary

This document is the authoritative design of **where Himmah's data lives and how it moves**: the Firestore collection topology, the Hive box schema, the ID strategy, the synchronization envelope and delta-merge protocol, versioning/migration policy, and the (deferred) SQLite position. Tasks 5–7 (domain entities, repository contracts, goal & habit data model) implement exactly what is specified here; the code registries (`hive_type_ids.dart`, `hive_box_names.dart`, `firestore_paths.dart`) pin its constants into the build.

**Scope boundary:** structural design of storage and sync. Runtime *flows* (who calls what, when) are owned by the System Architecture Document §2.5–§2.9 and referenced, not repeated. Entity *field-level* modeling beyond what topology requires is owned by Tasks 5 and 7.

**The design in one paragraph:** Hive is the UI's single source of truth (ADR-010); Firestore is the sync/relay layer. Every entity has a client-generated **UUIDv7** ID, carries a standard **sync envelope**, and lives in a **per-user Firestore subcollection** mirrored by a **per-user-namespaced Hive box**. Writes are enqueued as **field deltas** and pushed with Firestore merge semantics — which yields the per-field last-write-wins conflict behavior promised in System Architecture §2.7 *by construction*, with explicit surfacing only for high-stakes fields. Day-bucketed data (KPI, journal, logs) uses **local-date keys**; migrations are additive and lazy.

---

## 2. Detailed Design

### 2.1 Topology Principles

1. **Per-user data lives under `users/{uid}`** as subcollections. This shards writes naturally (no hotspots), makes security rules trivially ownable, and makes GDPR deletion a subtree operation.
2. **Current state vs. event log are separated.** Small mutable state (a goal, a habit, quran memorization) lives in state collections/boxes; append-mostly history (completions, sessions, health entries) lives in log collections/boxes. Dashboards read state; analytics read logs.
3. **Typed unified logs over per-type collections** where the KPI engine reads them together (worship, health): one query instead of five.
4. **Deterministic natural keys** where the domain has one (`kpi_daily/{yyyy-MM-dd}`, `journal_entries/{yyyy-MM-dd}`, `partnerships/{uidA_uidB}` sorted): idempotent upserts, no duplicate-detection logic.
5. **Nothing the UI renders ever waits on Firestore** (ADR-010). Every read below is a Hive read; Firestore appears only in the sync engine.

### 2.2 ID Strategy

| Aspect | Decision |
|---|---|
| Generator | **UUID v7** (time-ordered, 128-bit), generated **on device at creation time** — mandatory for offline-first creation. Package: `uuid ^4.x` (added to `pubspec.yaml` in Task 5, the first task that generates IDs; recorded in the Stack Lock at that time). |
| Why v7 over v4 | Creation-time ordering embedded in the key: chronological sort without a field read, natural sync-queue ordering, better key locality in Hive. |
| Firestore hotspot note | Monotonic IDs can hotspot *high-write shared collections*. Himmah's writes shard per-user (a person logs a handful of events daily), so the concern does not apply. Re-evaluate only if a future global collection (community feed) exceeds ~500 sustained writes/sec. |
| Natural keys | `kpi_daily` and `journal_entries` use local-date strings `yyyy-MM-dd`; `partnerships` uses `sort(uidA,uidB).join('_')` — deterministic, duplicate-proof. |
| Device ID | One UUIDv7 per install, kept in secure storage; stamped into the sync envelope (`by`) for echo-suppression (a device skips applying its own writes when they return via listener). |

### 2.3 The Sync Envelope

Every syncable document (Firestore) and record (Hive) embeds the same envelope:

| Field | Type | Meaning |
|---|---|---|
| `v` | int | Schema version of this record's shape (see §2.10). |
| `createdAt` | UTC timestamp | Set once at creation (client clock; display only). |
| `updatedAt` | server timestamp | **Authoritative** ordering & conflict timestamp — set by Firestore on every push (SysArch §2.7's clock-skew defense). |
| `clientUpdatedAt` | UTC timestamp | Client clock at last local edit; drives *local* UI ordering before first sync. |
| `deleted` | bool | Soft-delete flag (§2.9.5). |
| `by` | string | Device ID of last writer (echo-suppression). |

### 2.4 Firestore Collections

```
users/{uid}                                   profile + preferences document
├── goals/{goalId}                            all goal types, incl. learning (category field)
│   └── comments/{commentId}                  own + partner comments (SysArch §2.9)
├── goal_logs/{logId}                         completion events: goalId, localDate, status, pct
├── habits/{habitId}
├── habit_logs/{logId}                        habitId, localDate, status
├── worship_logs/{logId}                      type: prayer|adhkar|quran_session|fasting|charity
├── study_sessions/{sessionId}                learning: goalId, minutes, notes
├── health_logs/{logId}                       type: water|exercise|sleep|weight
├── journal_entries/{yyyy-MM-dd}              one per local day (natural key)
├── kpi_daily/{yyyy-MM-dd}                    precomputed category + life scores (natural key)
├── state/{stateId}                           singletons: quran | gamification | streaks
├── reminders/{reminderId}                    reminder configs (multi-device source of truth)
├── achievements/{achievementId}              unlocked achievement records
├── devices/{deviceId}                        FCM token, platform, lastSeen (M8)
└── reports/{reportId}                        RESERVED (M6 report cache)

partnerships/{pairId}                         ROOT collection — shared by two users
                                              memberUids[2], status: pending|active|dissolved

content/{...}                                 RESERVED, global read-only (verses/hadith library)
```

**Entity relationships:**

```mermaid
erDiagram
    USER ||--o{ GOAL : owns
    USER ||--o{ GOAL_LOG : owns
    USER ||--o{ HABIT : owns
    USER ||--o{ HABIT_LOG : owns
    USER ||--o{ WORSHIP_LOG : owns
    USER ||--o{ STUDY_SESSION : owns
    USER ||--o{ HEALTH_LOG : owns
    USER ||--o{ JOURNAL_ENTRY : owns
    USER ||--o{ KPI_DAILY : owns
    USER ||--o{ REMINDER : owns
    USER ||--o{ ACHIEVEMENT : earned
    USER ||--o| QURAN_STATE : "state/"
    USER ||--o| GAMIFICATION_STATE : "state/"
    GOAL ||--o{ GOAL_LOG : "logged by (goalId)"
    GOAL ||--o{ COMMENT : "subcollection"
    GOAL ||--o{ STUDY_SESSION : "when learning (goalId)"
    HABIT ||--o{ HABIT_LOG : "logged by (habitId)"
    PARTNERSHIP }o--|| USER : "memberUids[0]"
    PARTNERSHIP }o--|| USER : "memberUids[1]"
    GOAL }o--o| PARTNERSHIP : "sharedWith ⊆ partner uid"
```

Cardinality constraints the schema enforces: a `GOAL_LOG` references exactly one `GOAL` via `goalId` (app-enforced; Firestore has no FK); `journal_entries` and `kpi_daily` are 0..1 per user per local day (key-enforced); a `PARTNERSHIP` has exactly two `memberUids` (rules-enforced); a goal's `sharedWith` may only contain the active partner's uid (rules-enforced via partnership lookup).

### 2.5 Required Composite Indexes

| Collection | Index | Serves |
|---|---|---|
| `goal_logs` | `goalId ASC, localDate DESC` | goal detail history |
| `goal_logs` | `localDate DESC` (single-field, auto) | "today/date-range across goals" (KPI) |
| `habit_logs` | `habitId ASC, localDate DESC` | habit calendar/streaks |
| `worship_logs` | `type ASC, localDate DESC` | per-type worship history |
| `health_logs` | `type ASC, localDate DESC` | weight trend, water history |
| `goals` (collection group) | `sharedWith ARRAY_CONTAINS, updatedAt DESC` | partner's "shared with me" view (SysArch §2.9) |
| all syncable | `updatedAt ASC` (single-field, auto) | pull-checkpoint queries (§2.9.3) |

Indexes are committed as `firestore.indexes.json` when the first consuming feature lands (M2); this table is their source of truth.

### 2.6 Security Rules Model

Full rules ship with the features that need them (M1 auth → M7 sharing); the **invariants** are fixed now:

1. Default deny; `users/{uid}/**` readable/writable only by `request.auth.uid == uid`.
2. Partner read on goals **only** via `request.auth.uid in resource.data.sharedWith` (collection-group rule) — partner access is data-driven, never role-driven.
3. Comments: partner may **create** under a shared goal (`authorUid == request.auth.uid`, goal's `sharedWith` contains them — parent `get()`); author-only edit/delete; **never** goal edit rights.
4. `partnerships/{pairId}`: readable/writable only by `memberUids`; `pairId` must equal the sorted-uid key; `memberUids` immutable after create.
5. Every write must preserve envelope integrity: `updatedAt == request.time` (server time), `v` present.

Skeleton (illustrative, finalized per-milestone with emulator tests per Testing Strategy):

```
match /users/{uid} {
  allow read, write: if request.auth != null && request.auth.uid == uid;
  match /goals/{goalId} {
    allow read, write: if request.auth.uid == uid;
    match /comments/{commentId} {
      allow read: if request.auth.uid == uid || isSharedPartner(uid, goalId);
      allow create: if isSharedPartner(uid, goalId)
                    && request.resource.data.authorUid == request.auth.uid;
      allow update, delete: if resource.data.authorUid == request.auth.uid;
    }
  }
  // all other subcollections: owner-only (default block above)
}
match /{path=**}/goals/{goalId} {   // partner read via collection group
  allow read: if request.auth != null
              && request.auth.uid in resource.data.sharedWith;
}
match /partnerships/{pairId} {
  allow read, update: if request.auth.uid in resource.data.memberUids;
  allow create: if request.auth.uid in request.resource.data.memberUids
                && request.resource.data.memberUids.size() == 2;
}
```

### 2.7 Hive Schema (Local — the Source of Truth)

**Box naming:** every per-user box is namespaced `u_{uid}_{name}` (registry: `hive_box_names.dart`). Rationale — Design Decision 5: account switching on one device (couples reality) must never mix or destroy another account's unsynced data.

| Box (per user unless noted) | Kind | Mirrors / holds |
|---|---|---|
| `settings` *(global, unencrypted-safe)* | Box | locale, theme, onboarding flags — pre-auth needs |
| `u_{uid}_profile` | Box | user profile + preferences doc |
| `u_{uid}_goals` | Box | goals (state; dashboard-hot) |
| `u_{uid}_goal_logs` | **LazyBox** | completion history (years of data) |
| `u_{uid}_goal_comments` | LazyBox | comments incl. partner's |
| `u_{uid}_habits` | Box | habits (state) |
| `u_{uid}_habit_logs` | LazyBox | habit history |
| `u_{uid}_worship_logs` | LazyBox | typed worship events |
| `u_{uid}_study_sessions` | LazyBox | learning sessions |
| `u_{uid}_health_logs` | LazyBox | typed health events |
| `u_{uid}_journal` | LazyBox | key = `yyyy-MM-dd` |
| `u_{uid}_kpi_daily` | Box | key = `yyyy-MM-dd` (dashboard-hot; bounded: 1 record/day) |
| `u_{uid}_state` | Box | quran / gamification / streaks singletons |
| `u_{uid}_reminders` | Box | reminder configs |
| `u_{uid}_achievements` | Box | unlocked achievements |
| `u_{uid}_partnership` | Box | partnership doc mirror |
| `u_{uid}_sync_queue` | Box | pending delta operations (§2.9.2) — **persisted** (SysArch Decision 5) |
| `u_{uid}_sync_state` | Box | per-collection pull checkpoints, schema versions |
| `u_{uid}_shared_goals` | Box | partner's goals shared with me (read-only mirror) |

**Box kind rule:** `Box` (in-memory) for dashboard-hot, bounded state — this is what makes the <1s dashboard NFR mechanical; `LazyBox` for unbounded history — this is what keeps memory flat after years of data (ADR-005).

**Keys:** record key = entity ID (UUIDv7 or natural date key). Date-keyed boxes get chronological iteration for free; v7-keyed boxes get creation-ordered iteration for free.

**Encryption:** all `u_{uid}_*` boxes open with the AES-256 cipher whose key lives in platform secure storage (ADR-005; wired in the storage-foundation task). The global `settings` box holds nothing sensitive by policy.

**TypeId registry:** Hive typeIds are **permanent** — reuse or renumbering corrupts existing installs. The full allocation, with per-feature reserved ranges (0–9 sync, 10–19 user, 20–34 goals, 35–44 habits, 45–59 worship, 60–69 learning, 70–79 health, 80–89 journal, 90–99 KPI, 100–109 gamification, 110–119 notifications, 120–129 partnership; 130–223 unallocated), is pinned in code at `lib/core/constants/hive_type_ids.dart` with a uniqueness test. **Field indices inside adapters follow the same law:** append-only, never renumber, removed fields' indices stay reserved forever (documented at the adapter).

### 2.8 SQLite (Drift) — Deferred Position (per ADR-005)

**Status: deferred, slot pre-designed.** ADR-005 and the approved Stack Lock exclude SQLite from V1; the Founder's Task-4 scope names it, so this section makes the deferral *actionable* instead of vague:

- **Trigger conditions (any one):** (a) KPI trend queries over >2 years of logs exceed ~150 ms on mid-range hardware despite the `kpi_daily` precompute; (b) a feature requires ad-hoc multi-entity joins Hive can't serve (e.g., cross-category correlation analytics in V2 AI insights); (c) full-text search over journal/comments becomes a committed feature.
- **Slot:** Drift owns a **derived, rebuildable analytics cache only** — never source-of-truth data. Tables: `kpi_daily(date PK, worship, discipline, learning, health, productivity, relationships, life)`, `activity_facts(id PK, entity_type, entity_id, category, local_date, minutes, value, status)` — a flat star-lite fact table populated by a one-way projector from Hive logs. Losing it costs a rebuild, not data.
- **Migration path:** additive — introduce `drift`+generator into the exact-pin codegen bucket (Stack Lock revision), add the projector behind the existing repository interfaces; zero domain-layer change (ADR-006/008 seam working as designed).

### 2.9 Offline-First Synchronization Strategy

Mechanics only — the flow narrative is SysArch §2.5/§2.7.

**2.9.1 Write path (always local-first).** Repository writes to Hive synchronously → UI updates → a delta op is appended to `sync_queue` in the same call. No network on the critical path, ever.

**2.9.2 The delta queue.** Each op: `{opId: uuidv7, entityType, entityId, opType: create|update|delete, changedFields: {field: value}, baseUpdatedAt, enqueuedAt, attempts, status}`. Ops for the same entity **coalesce** (later fields merge over earlier, one op per entity in flight) — this bounds queue growth under rapid taps (water logging) and reduces Firestore writes.

**2.9.3 Push = per-field LWW by construction.** The engine pushes `changedFields` with Firestore **merge/update semantics** — only touched fields are written. Two devices editing *different* fields of the same doc offline therefore both land, no conflict at all; the same field edited on both sides resolves to the later server `updatedAt` — exactly SysArch §2.7's "per-field last-write-wins" without CRDT machinery. **High-stakes fields** (`visibility`, `sharedWith`, `deleted`, ownership — SysArch Decision 2): before pushing, the engine compares `baseUpdatedAt` with the server doc; a mismatch on these fields aborts the silent push and surfaces the §2.7 prompt.

**2.9.4 Pull.** Two channels: (a) **real-time listeners**, narrow by policy (SysArch Decision 4) — V1: `partnerships`, `collectionGroup('goals').where('sharedWith', arrayContains: uid)`, and shared-goal comments; (b) **checkpoint sweep** for own data across devices — per collection, `where updatedAt > lastCheckpoint orderBy updatedAt limit N`, applied to Hive, checkpoint advanced only after a full batch applies. Echo-suppression via envelope `by`. Incoming remote changes **lose** to a pending local delta on the same field (the local delta is newer by definition and will push next).

**2.9.5 Deletes.** Soft delete (`deleted: true`) is the sync-visible operation — tombstones propagate like any field. Hard deletion happens in exactly two places: local storage reclamation of old tombstones (after all devices' checkpoints pass them), and the GDPR account-deletion path (subtree purge; SysArch §5).

**2.9.6 Ordering & retries.** Queue drains oldest-first per entity; failures retry with exponential backoff + jitter, capped attempts then `status: error` surfacing the sync indicator (SysArch §2.11). Batched via Firestore batch writes (≤500 ops) where ops are independent.

### 2.10 Versioning & Migrations

| Layer | Policy |
|---|---|
| **Record shape (`v`)** | Integer per record. Readers (DTOs) tolerate all versions ≥ their floor via defaults; writers stamp the current version. **Lazy upgrade:** a record migrates when next written — no mass-migration jobs in V1. |
| **Hive adapters** | Append-only field indices; deprecated indices reserved forever (comment at the adapter + registry note). Enum adapters: never reorder values; append only. |
| **Local structural migrations** | `u_{uid}_sync_state` stores `localSchemaVersion`; a startup migration runner applies stepwise `migrateV(n→n+1)` functions (e.g., splitting a box) before boxes are handed to repositories. Each step idempotent. |
| **Firestore** | No enforced global schema; rules validate envelope presence, not full shape. Breaking reads are prevented by the DTO-tolerance rule above. |
| **Kill-switch** | Remote Config `minSupportedSchemaVersion` (activated when Remote Config wiring lands) can force-upgrade clients too old to read current data — an escape hatch, not a routine tool. |

### 2.11 Backup Strategy

- **Cloud:** Firestore Point-in-Time Recovery enabled + weekly scheduled exports to a GCS bucket once the project leaves the personal-validation phase (ops setting, tracked in the CI/CD/ops task).
- **Local:** Hive boxes are rebuildable from Firestore for synced data; the only irreplaceable local state is the pending `sync_queue`, which is why it is persisted and why sign-out is blocked while it is non-empty (§3, Edge Cases).
- **User-facing export:** JSON export of the user's subtree (PRD data-ownership right) — reserved surface, implemented with the profile/data settings feature.

---

## 3. Best Practices

- **Firestore:** per-user subcollections for ownership + write sharding; merge/update writes (never blind `set`) to preserve concurrent field edits; collection-group queries only where a real cross-user pattern exists (shared goals) and always paired with a rules gate; indexes declared in-repo, not clicked into the console.
- **Hive:** in-memory boxes only for bounded, hot state; LazyBox for history; permanent typeIds/field indices with a registry + test; open boxes once at session start, not per read.
- **Offline-first:** the queue is durable (survives process death — SysArch Decision 5); deltas not snapshots (bandwidth, conflict surface); server timestamps for ordering (clock-skew immunity); echo-suppression to avoid rebuild loops.
- **Clean Architecture:** everything in this document lives **below** the repository interfaces — Tasks 5–6 will show the domain layer has no idea any of this exists. That seam is what makes the Drift deferral (§2.8) genuinely additive.
- **Security:** authorization is rules-enforced server-side (client checks are UX); partner access derived from data (`sharedWith`) validated against the partnership doc, never from a trusted client claim.
- **Performance/scale:** dashboard reads = in-memory box lookups (mechanically <1s NFR); KPI reads the `kpi_daily` precompute, not raw logs (SysArch Decision 1); unified typed logs cut Firestore read counts on the KPI path by ~5×.

## 4. Design Decisions

**D1 — UUIDv7 client-generated IDs.** *Reason:* offline creation is non-negotiable; v7 adds free chronological ordering. *Alternatives:* Firestore auto-IDs (rejected — require the online SDK path at creation and provide no local ordering); v4 (workable, strictly less useful); Snowflake-style (needs coordination). *Trade-off:* theoretical hotspotting is neutralized by per-user sharding (§2.2). *Long-term:* IDs stay valid across any future backend migration (ADR-002 exit path).

**D2 — Delta queue + merge writes as the conflict mechanism.** *Reason:* delivers §2.7's per-field LWW with zero CRDT complexity; different-field concurrency simply never conflicts. *Alternatives:* whole-document LWW (silently drops the other device's field edits — rejected); full CRDT (cost >> conflict frequency for a 1–2-user-per-dataset product — rejected, per SysArch Decision 2). *Cons:* queue coalescing logic must be correct (unit-tested in the sync task). *Long-term:* Family Mode raises concurrency; this mechanism scales to it, with the high-stakes list (not the mechanism) growing.

**D3 — Unified typed logs (`worship_logs`, `health_logs`).** *Reason:* the KPI engine's date-range reads become one query per domain instead of five; one Hive box iteration per domain. *Alternatives:* per-type collections (rejected: read amplification on the hottest path). *Cons:* type-discriminated DTOs are slightly more involved (Task 7's problem, accepted). 

**D4 — Natural date keys for `kpi_daily` and `journal_entries`.** *Reason:* idempotent recomputes/upserts, duplicate-proof by construction, free range scans. *Trade-off:* journal is thereby one-entry-per-day — matching the PRD's daily-journal model; multiple notes per day live inside the entry's sections.

**D5 — Per-user-namespaced Hive boxes.** *Reason:* account switching on a shared device (a real couples scenario) must never mix accounts or destroy unsynced data on sign-out. *Alternative:* wipe-on-signout (rejected: destroys a non-empty sync queue → real data loss). *Cons:* more open boxes; mitigated by opening per signed-in user only. *Guard:* sign-out with a non-empty queue warns and requires explicit confirmation.

**D6 — Local-date strings (`yyyy-MM-dd`) for day-bucketing + UTC timestamps for ordering.** *Reason:* "did I pray Fajr *today*" is a local-calendar fact; UTC bucketing shifts a Maghrib prayer into tomorrow across timezones. Ordering, by contrast, needs an absolute clock. Hijri dates are *derived at read time* from the local date (calendar settings), never stored as keys. *Edge (travel/DST):* the local date at the moment of logging wins; recomputes accept the recorded bucket.

**D7 — Soft-delete tombstones as the only sync-visible delete.** *Reason:* hard deletes cannot propagate to offline devices; tombstones can. *Cost:* storage until reclamation (§2.9.5) — trivial at this data size.

## 5. Edge Cases

| Case | Handling |
|---|---|
| Same field edited on two offline devices | Later server `updatedAt` wins (§2.9.3); non-high-stakes → silent, logged. |
| Different fields, same doc, two devices | Both land via merge writes — no conflict exists (§2.9.3). |
| High-stakes field conflict (`sharedWith`, `deleted`…) | Push aborted, §2.7 prompt raised; queue op held pending user choice. |
| Sign-out with non-empty sync queue | Blocking warning; user must confirm (data-loss consequence stated) or wait for drain. Boxes are per-user, so re-login restores the queue intact either way. |
| Same account, two devices, first sync of a fresh device | Checkpoint sweep from epoch pulls full subtree in batches; UI usable immediately with progressive fill. |
| Account deleted (GDPR) while partner offline | Partner's listener/next sweep receives partnership `dissolved` + shared-goal tombstones; local mirrors cleared per SysArch §5's edge-case table. |
| Clock skew / wrong device clock | Ordering uses server `updatedAt` only; `clientUpdatedAt` is cosmetic pre-sync (§2.3). |
| Duplicate rapid actions (water ×5 taps) | Distinct log entities by design (5 waters is 5 facts); *duplicate submissions* of the same entity coalesce in the queue (§2.9.2). |
| Hive box corruption | Detected at open → box recreated → flagged in `sync_state` → full re-pull for that collection (source of truth for synced data is recoverable; queue box corruption is the one true-loss case, logged to Crashlytics). |
| Timezone change mid-day | D6: bucket = local date at logging moment; streak math tolerates one dual-entry day rather than punishing travel. |
| Listener misses events (app killed) | Checkpoint sweep on next start covers gaps — listeners are latency optimization, sweep is the correctness mechanism. |
| Firestore quota/cost spike from a bug | Queue rate-limits per entity type + batch pushes (§2.9.6); Crashlytics alert on abnormal attempt counts. |

## 6. Risks

| Category | Risk | Mitigation |
|---|---|---|
| Technical | TypeId/field-index reuse corrupts installed bases | Code registry + uniqueness test (this task); append-only law in §2.7; review checklist item on every adapter PR. |
| Technical | Queue coalescing bug drops a field edit | Property-based unit tests on the coalescer (sync task); deltas logged in debug builds. |
| Product | One-entry-per-day journal key proves too restrictive | Entry sections absorb multiple notes; if a true multi-entry need emerges, `journal_entries` gains v7-keyed docs with a `localDate` field — additive migration, pre-noted here. |
| Security | Collection-group goal rule leaks beyond intended partners | Rule requires `sharedWith` membership *and* M7 adds partnership cross-check; emulator rule tests are a merge gate (Testing Strategy). |
| Performance | `goals` box grows unbounded (archived goals) with in-memory kind | Archived goals migrate to a lazy `goal_archive` box (reserved name in registry) when count exceeds threshold — additive, local-only migration. |
| Scalability | Unified logs grow large per user over years | LazyBox + date-key range access locally; Firestore queries always date-bounded; §2.8 Drift trigger is the pressure valve. |

## 7. Future Considerations

- **AI Coach (V2):** reads the same logs/`kpi_daily` — the feature-extraction projector lands behind existing repositories; no schema change. The flat `activity_facts` design in §2.8 doubles as its feature store if Drift activates.
- **Family Mode:** `sharedWith` becomes multi-member; `partnerships` generalizes to `circles/{circleId}` (memberUids n≤~8) — additive collection, same rules pattern. High-stakes list grows (D2).
- **Teams/Organizations:** true tenancy (`orgs/{orgId}/…`) remains **unresolved by design** (flagged in SysArch §7) — do not force the couples model onto it.
- **Web/Desktop:** Firestore + this sync engine are platform-neutral; Hive CE web support is the item to re-verify at that milestone (Stack Lock §7).
- **Smartwatch:** consumes a reduced mirror (today's goals/prayers) via the phone; no schema impact.
- **Public API:** the per-user subtree is already the natural API resource boundary; envelope `v` becomes the API versioning anchor.

## 8. Dependencies

**Depends on:** `00_DOCUMENTATION_STANDARDS.md`; ADR-002/005/006/008/010; System Architecture §2.4–§2.9, §4 (Decisions 1–5); Technology Stack Lock (Hive CE baseline; `uuid` to be added at Task 5).
**Referenced by (forthcoming):** Task 5 (entities mirror §2.4 shapes), Task 6 (repository contracts expose these stores), Task 7 (goal/habit models implement §2.4 + §2.7 rows), the sync-engine task (§2.9 verbatim), Testing Strategy (rules-emulator + coalescer tests), `firestore.indexes.json` (§2.5), Security Rules file (§2.6).

## 9. Review Checklist

```
☑ Complete   ☑ Consistent with PRD   ☑ Consistent with prior architecture documents
☑ Scalable   ☑ Secure   ☑ Offline-first compliant   ☑ Firebase compatible
☑ Flutter best practices followed   ☑ Ready for implementation
```

## 10. Approval Status

**Status:** Ready for Review

**Open item for the Founder:** confirm the SQLite position (§2.8 keeps it deferred per ADR-005 with a pre-designed slot) — or direct an ADR revision to activate Drift in V1.

**New Terms Introduced:** *sync envelope, delta queue, checkpoint sweep, echo-suppression, tombstone, high-stakes field list, natural date key* — flagged for the Glossary.

---

**Revision 1.1 (July 3, 2026) — additive extension for the Task-5 domain model** (Founder directive; zero changes to existing collections, sync, or policies):
- **New per-user subcollections / boxes:** `daily_checkins/{yyyy-MM-dd}` (natural date key, like journal), `tags`, `categories` (user-defined, maps to a KPI dimension; feature V1.5), `attachments` (metadata; binaries in Firebase Storage; future), `ai_insights` (future, behind `AIRecommendationPort`). All follow the standard envelope, D1/D6/D7 unchanged.
- **In-app notification center is local-only by design** — per-device Hive box (`u_{uid}_notifications`), no Firestore collection, no envelope: the underlying events already sync; read-state does not need to.
- **Shared Habits reserved as a state of Habit** (`shareScope` + `sharedWith`, mirroring goals). Domain-ready now; the habits collection-group index (§2.5 pattern) and rules gate (§2.6 invariant 2 pattern) activate additively when the feature ships.
- **Envelope refinement:** `deleted: bool` → `deletedAt: timestamp?` (§2.3, §2.9.5) — tombstone reclamation now keys on the deletion instant. `SyncMeta` surfaces `version` read-only to the domain.

**Revision 1.2 (July 3, 2026) — additive planning-metadata extension** (Founder directive): new per-user subcollection/box `goal_templates` (GoalTemplate aggregate, PRD FR-15.2); Goal/Habit gain nullable/defaulted planning fields (difficulty, energyLevel, estimatedDuration, searchKeywords, metadata) and Goal gains embedded `dependencies` (GoalDependency value object) — all envelope rules, keys, indexes, and sync semantics unchanged; typeIds 31/32/135/136 allocated append-only.

**Revision 1.3 (July 3, 2026) — measurable goals + reserved domain events** (Founder directive, additive): Goal gains embedded `metric` (GoalMetric value object — measurementType/target/current/unit; null = completion-only goal) and GoalLog gains `measuredValue` (the per-day fact behind the metric's aggregate state); GoalTemplate carries a blueprint metric whose progress resets on instantiation. TypeIds 33/34 allocated (goals range now exactly full). Domain events (`DomainEvent` contract + GoalCompleted/HabitChecked/BadgeUnlocked/ReminderTriggered shapes) are reserved **in-memory only** — no bus, no persistence, no typeIds; an event outbox is a future decision with its own revision.

**Revision 1.4 (July 3, 2026) — metric strategies + domain clock** (Founder directive, additive): GoalMetric gains `strategy` (GoalMetricStrategy sealed union — boolean/accumulated/runningTotal/latestValue/average/maximum/minimum/percentage/custom(key); typeId 140, opening the 140–149 goals-extension range) and `sampleCount` (state required by average, has-data gate for minimum); progress/achievement math is strategy-aware (minimum inverts). `DomainClock` port added to core/domain — domain logic never calls `DateTime.now()` directly. Domain events remain in-memory-only per rev 1.3. No storage-topology changes.
