# Himmah (هِمّة) — Technology Stack Lock

**Document Version:** 1.1
**Status:** Approved
**Last Updated:** July 3, 2026
**Type:** Implementation-phase engineering baseline (follows `00_DOCUMENTATION_STANDARDS.md`; sits alongside, but is not part of, the 10-document architecture sequence).
**Repository location on approval:** `docs/TECHNOLOGY_STACK_LOCK.md` (version-controlled with the code).

---

## Table of Contents

1. Executive Summary
2. Detailed Design
   - 2.1 Pinning Philosophy (the rule that governs every entry)
   - 2.2 Toolchain Baseline (Flutter & Dart)
   - 2.3 Runtime Dependency Baseline
   - 2.4 Code-Generation & Lint Toolchain Baseline
   - 2.5 The analyzer 7.x Compatibility Cluster
   - 2.6 Per-Package Detail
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

This document fixes the **exact technology baseline** for Himmah and defines the rules for how that baseline is allowed to change. It is the authoritative answer to "what version of X are we on, and why?" — every other engineering artifact (the `pubspec.yaml`, CI configuration, and the SRS) defers to it.

**Scope:** Versions, version-constraint *style* (exact pin vs. semantic range), known cross-package compatibility hazards, and the upgrade procedure. It does **not** re-justify *why* each package was chosen — that reasoning lives in the Architecture Decision Record (ADR-001 through ADR-010) and is referenced, not repeated, here.

**The one-paragraph version:** Himmah targets Flutter 3.44 (Dart 3.12). Runtime libraries use caret (`^`) ranges; the code-generation and lint toolchain is **exact-pinned** because those packages share an `analyzer` dependency and a single stray upgrade can break the entire build. Reproducibility across machines and CI is guaranteed by **committing `pubspec.lock`** (this is an application, not a published library). Upgrades are deliberate, batched, and verified — never incidental.

**Why now:** Freezing the stack before any production code references these packages is the cheapest possible moment to do it. After hundreds of files depend on Riverpod 3's API or Freezed 3's syntax, a major-version surprise is expensive; today it is free.

---

## 2. Detailed Design

### 2.1 Pinning Philosophy

The "pin exactly vs. use a range" question has **one answer per dependency bucket**, applied uniformly. This is the rule the rest of the document instantiates.

| Bucket | Constraint style | Reproducibility mechanism | Rationale |
|---|---|---|---|
| **SDK (Flutter/Dart)** | Range with a floor (`>=3.8.0 <4.0.0`) | Documented + `flutter --version` in CI | The team controls its own SDK; a floor prevents "works on my machine," the `<4.0.0` ceiling blocks an unvetted major. |
| **Runtime libraries** | Caret (`^major.minor.patch`) | **Committed `pubspec.lock`** | Caret allows compatible patch/minor fixes; the committed lock file is what actually makes every checkout and CI run resolve to identical versions. |
| **Codegen + lint toolchain** | **Exact pin** (`major.minor.patch`, no caret) | Exact pin **and** lock file | These packages share a transitive `analyzer` dependency (§2.5). A caret-driven `pub upgrade` of one can silently pull an incompatible `analyzer` and break code generation for the whole project. Exact pins make every bump a conscious, reviewed act. |
| **Test-only** | Caret | Lock file | Low blast radius; standard caret is sufficient. |

**The decisive practice — commit `pubspec.lock`:** Because Himmah is an application (not a library consumed by others), its `pubspec.lock` is committed to version control. This is the primary lock mechanism: with the lock file present, `flutter pub get` resolves to the exact versions recorded, regardless of what newer versions exist on pub.dev. Exact-pinning the codegen cluster in `pubspec.yaml` is defense-in-depth *on top of* this, targeted at the one bucket where an accidental `pub upgrade` is most damaging.

> **Practical note on exact patch numbers (and the sandbox constraint):** The exact patch versions for the exact-pinned cluster are taken from the *first successful resolve on a real machine* — i.e., read out of the generated `pubspec.lock` after the initial `flutter pub get`, then written back into `pubspec.yaml` as exact pins. The version numbers in this document reflect the latest known releases at authoring time; treat them as the **target**, and confirm the exact patch from your `pubspec.lock`. (The authoring environment cannot reach pub.dev to resolve them directly — see the project README's verification workflow.)

---

### 2.2 Toolchain Baseline (Flutter & Dart)

| Component | Locked baseline | Constraint | Notes |
|---|---|---|---|
| **Flutter SDK** | 3.44.x (stable channel) | `flutter: ">=3.44.0"` | Current stable as of mid-2026. Impeller-only on Android; Material 3 is the design foundation (ADR-001). |
| **Dart SDK** | 3.12 (bundled with Flutter 3.44) | `sdk: ">=3.8.0 <4.0.0"` | Floor set below the bundled version (3.12) to give contributors a small compatibility window on recent stable releases while still satisfying the codegen cluster's analyzer-7.x requirements. |

**Why this Flutter version:** It is the current stable release, it is what the latest FlutterFire, Riverpod 3, and go_router 14 are tested against, and standardizing the whole team on one stable version eliminates an entire class of "resolves on mine, not on yours" failures.

**Why the Dart floor is `3.8.0` and not `3.12`:** Pinning the floor to exactly the bundled Dart (3.12) would force every contributor onto the single newest toolchain immediately and reject anyone one stable release behind. A `3.8.0` floor is high enough that every codegen package in §2.4 resolves cleanly, while leaving a small, deliberate buffer. **Caveat:** if the team adopts Dart 3.10+ *dot-shorthands* or Dart 3.12 *private named parameters* in source, the floor must be raised to match — that is a conscious decision recorded as a future revision, not a silent drift.

---

### 2.3 Runtime Dependency Baseline

All runtime libraries use caret ranges; reproducibility is via the committed lock file (§2.1).

| Package | Locked baseline | Constraint | ADR | Introduced |
|---|---|---|---|---|
| `flutter_riverpod` | 3.0.x | `^3.0.0` | ADR-003 | M0 |
| `riverpod_annotation` | 3.0.x | `^3.0.0` | ADR-003/009 | M0 |
| `go_router` | 14.x | `^14.0.0` | ADR-004 | M0 |
| `hive_ce` | 2.x | `^2.0.0` | ADR-005 | M0 |
| `hive_ce_flutter` | 2.x | `^2.0.0` | ADR-005 | M0 |
| `flutter_secure_storage` | 9.2.x | `^9.2.0` | ADR-002 (security) | M0 |
| `firebase_core` | 3.x | `^3.0.0` | ADR-002 | M0 |
| `firebase_auth` | 5.x | `^5.0.0` | ADR-002 | M0 |
| `cloud_firestore` | 5.x | `^5.0.0` | ADR-002 | M0 |
| `firebase_storage` | 12.x | `^12.0.0` | ADR-002 | M0 |
| `firebase_messaging` | 15.x | `^15.0.0` | ADR-002 | M0 |
| `firebase_crashlytics` | 4.x | `^4.0.0` | ADR-002 | M0 |
| `firebase_analytics` | 11.x | `^11.0.0` | ADR-002 | M0 |
| `firebase_remote_config` | 5.x | `^5.0.0` | ADR-002 | M0 |
| `connectivity_plus` | 6.x | `^6.0.0` | ADR-010 | M0 |
| `freezed_annotation` | 3.x | `^3.0.0` | ADR-006 (entities) | **M1** |
| `json_annotation` | 4.9.x | `^4.9.0` | ADR-002 (DTOs) | **M1** |
| `equatable` | 2.0.x | `^2.0.7` | ADR-006 | M0 |
| `logger` | 2.4.x | `^2.4.0` | ADR-002 (Crashlytics) | M0 |
| `intl` | 0.20.x | `^0.20.0` | Localization | M0 |

> **Firebase major-version watch:** The FlutterFire packages release frequently and have shipped breaking native-SDK bumps recently (iOS 12 / Android 34 / JS 12). The majors above are the known-good baseline; if your first `flutter pub get` resolves a higher major (e.g., `firebase_core 4.x`), that is acceptable **provided the whole Firebase suite moves together** — they must all be on the same generation. Never mix, e.g., `firebase_core 3.x` with `firebase_auth 6.x`.

---

### 2.4 Code-Generation & Lint Toolchain Baseline

These are **exact-pinned** (the table shows the target; confirm patch from `pubspec.lock`).

| Package | Target version | Constraint style | Purpose | Introduced |
|---|---|---|---|---|
| `build_runner` | 2.10.x | exact | Runs all generators | M0 |
| `riverpod_generator` | 3.0.x | exact | Generates Riverpod providers | M0 |
| `riverpod_lint` | 3.0.x | exact | Riverpod-specific lints/assists | M0 |
| `custom_lint` | 0.7.x | exact | Hosts `riverpod_lint` | M0 |
| `hive_ce_generator` | 2.x | exact | Generates Hive `TypeAdapter`s | M0 |
| `freezed` | 3.2.5 | exact | Generates immutable entities/unions | **M1** |
| `json_serializable` | 6.9.x | exact | Generates `fromJson`/`toJson` | **M1** |
| `flutter_lints` | 5.x | `^5.0.0` (range — see note) | Baseline lint ruleset | M0 |
| `mocktail` | 1.0.x | `^1.0.4` | Test mocking (no codegen) | M0 |

> **`flutter_lints` is the one intentional range in this group.** It contains no generators and no `analyzer` coupling that affects the build — it only adds/removes *style* lints. A new major (a `6.x` may exist by now) is a low-risk, opt-in upgrade. It is therefore kept on a caret range rather than exact-pinned. (Adopting a new major may surface new warnings, which is a deliberate cleanup task, not a breakage.)

---

### 2.5 The analyzer 7.x Compatibility Cluster

This is the single most important compatibility fact in the project. Every code generator and the lint host depend, transitively, on the `analyzer` package (and `source_gen`/`build`). As of this baseline they have all migrated to **analyzer 7.x** (the `element2` model). They resolve together *only* if they agree on that `analyzer` generation.

```mermaid
graph TD
    subgraph Cluster["Must share a compatible analyzer (7.x) + source_gen/build"]
        BR["build_runner 2.10.x"]
        RG["riverpod_generator 3.0.x"]
        RL["riverpod_lint 3.0.x"]
        CL["custom_lint 0.7.x"]
        FR["freezed 3.2.5"]
        JS["json_serializable 6.9.x"]
        HG["hive_ce_generator 2.x"]
    end
    ANALYZER["analyzer 7.x"]
    BR --> ANALYZER
    RG --> ANALYZER
    RL --> ANALYZER
    CL --> ANALYZER
    FR --> ANALYZER
    JS --> ANALYZER
    HG --> ANALYZER

    style ANALYZER fill:#1E426B,color:#fff
    style Cluster fill:#FFF8E7
```

**Failure signature:** if any one of these lags behind (pinned to analyzer 6.x while the others want 7.x), `flutter pub get` fails with a "version solving failed" error naming `analyzer` or `source_gen`. **The most frequent offender is `custom_lint`/`riverpod_lint`**, whose release cadence sometimes trails a brand-new Dart/analyzer by a few weeks.

**Standing mitigations (also see Risks §6):**
1. Bump the whole cluster **together**, never individually.
2. If solving fails immediately after a Dart SDK upgrade, the lint host (`custom_lint` + `riverpod_lint`) is the first suspect — temporarily removing it unblocks generation while you wait for its compatible release, at the cost of losing Riverpod lints until restored.
3. `riverpod_lint` dictates the compatible `custom_lint` version — let `riverpod_lint` drive that pin rather than choosing `custom_lint` independently.

---

### 2.6 Per-Package Detail

Each entry covers the four required points: **version rationale · pin vs. range · known compatibility issues · upgrade strategy.** The *why this package at all* is in the referenced ADR and not repeated.

#### Flutter SDK — 3.44.x
- **Version rationale:** Current stable; the version FlutterFire, Riverpod 3, and go_router 14 are validated against.
- **Pin vs. range:** Floor (`>=3.44.0`), enforced by a version check in CI.
- **Compatibility issues:** 3.44 is Impeller-only on Android (legacy Skia path removed) — validate rendering on real Android hardware. Material/Cupertino decoupling is announced but **not yet shipped**, so `package:flutter/material.dart` remains correct.
- **Upgrade strategy:** Follow the stable channel; adopt a new stable only after a deliberate test pass (analyze + full test suite + a manual smoke on both platforms). Pin the CI runner's Flutter version explicitly so the team and CI never diverge.

#### Dart SDK — 3.12 (bundled)
- **Version rationale:** Ships with Flutter 3.44; not independently selectable.
- **Pin vs. range:** `>=3.8.0 <4.0.0` (floor for codegen compatibility + buffer; ceiling blocks an unvetted Dart 4).
- **Compatibility issues:** Source that uses dot-shorthands (3.10+) or private named parameters (3.12) requires raising the floor accordingly.
- **Upgrade strategy:** Moves with Flutter; the `<4.0.0` ceiling forces an explicit decision when Dart 4 arrives.

#### flutter_riverpod / riverpod_annotation — 3.0.x
- **Version rationale:** Riverpod 3.0 is the current stable (since Sept 2025). Its API differs materially from 2.x — no `Ref` generic, `Notifier`/`AsyncNotifier` replace the removed `FamilyNotifier`, legacy providers moved to `legacy.dart`, automatic retry and auto-pause are built in. Standardizing on 3.x now avoids writing 2.x idioms that would later need rework (ADR-003).
- **Pin vs. range:** Caret (`^3.0.0`); runtime library, lock-file-reproduced. *(Its generator and lint, however, are exact-pinned — §2.4.)*
- **Compatibility issues:** Riverpod 3 is explicitly described by its authors as a "transition" major, with a 4.0 expected "relatively soon" — treat a future 4.x as a planned migration, not a routine bump. `riverpod_generator`/`riverpod_lint` are part of the analyzer cluster (§2.5).
- **Upgrade strategy:** Upgrade `flutter_riverpod`, `riverpod_annotation`, `riverpod_generator`, and `riverpod_lint` as one set, behind a feature branch, with the migration guide open and the full test suite as the gate.

#### go_router — 14.x
- **Version rationale:** Backs the 5-tab `StatefulShellRoute.indexedStack` shell (ADR-004). Now officially **feature-complete** (stable, bug-fixes only) — exactly what a long-lived project wants in its router.
- **Pin vs. range:** Caret (`^14.0.0`).
- **Compatibility issues:** `StatefulShellRoute`'s API has had breaking changes across past majors; pin the major and test navigation after any bump. If typed routes are adopted later, `go_router_builder` (3.x) joins the analyzer cluster (§2.5).
- **Upgrade strategy:** Low urgency given feature-complete status; bump for bug fixes, retest the shell + deep links.

#### hive_ce / hive_ce_flutter — 2.x
- **Version rationale:** The actively-maintained, drop-in continuation of Hive, chosen because the original `hive_generator` is **not** analyzer-7.x compatible and would break the modern build (ADR-005). API (`Hive`, `Box`, `TypeAdapter`) is unchanged.
- **Pin vs. range:** Caret for the runtime packages; `hive_ce_generator` exact-pinned (§2.4).
- **Compatibility issues:** `hive_ce_generator` is in the analyzer cluster (§2.5). TypeAdapter schema evolution requires disciplined manual versioning (a data-migration concern owned by the Database Design Document).
- **Upgrade strategy:** Bump runtime + generator together; never change a persisted adapter's field IDs without a migration path.

#### Firebase suite — `firebase_core` 3.x and siblings
- **Version rationale:** The integrated backend (ADR-002). The listed majors are the known-good generation as of this baseline.
- **Pin vs. range:** Caret per package — **but the entire suite must share one generation** (see §2.3 watch note).
- **Compatibility issues:** Frequent releases; periodic breaking native-SDK bumps (iOS/Android/JS) that can force minimum-OS or build-tool changes. A mixed-generation suite is the classic failure.
- **Upgrade strategy:** Upgrade all FlutterFire packages together; after a bump, rebuild native (iOS pods / Android Gradle) and run on real devices, since breakage is often native-side and invisible to `flutter analyze`.

#### flutter_secure_storage — 9.2.x
- **Version rationale:** Stores the AES key for the encrypted Hive box and other credentials in the platform keystore/keychain (Privacy & Security model).
- **Pin vs. range:** Caret (`^9.2.0`).
- **Compatibility issues:** Behavioral differences across Android keystore versions and on iOS Simulator vs. device — test key persistence on real hardware.
- **Upgrade strategy:** Routine caret; verify key persistence after any bump (a regression here can lock users out of the encrypted local DB).

#### connectivity_plus — 6.x
- **Version rationale:** Connectivity signal feeding the sync engine (ADR-010).
- **Pin vs. range:** Caret (`^6.0.0`).
- **Compatibility issues:** Reports reachability of an interface, not true internet access — treat as a hint; the sync layer must still handle a "connected but no route" state (covered in the System Architecture Sync Flow).
- **Upgrade strategy:** Routine caret.

#### freezed / freezed_annotation — 3.2.5 / 3.x  *(introduced Milestone 1)*
- **Version rationale:** Freezed 3.x is current (4.0 still in dev). It is the immutable-entity/union generator for the Domain layer (ADR-006). Note Freezed 3's syntax: classes are `sealed`/`abstract ... with _$X`, and `when`/`map` are removed in favor of Dart 3 pattern matching — the code we write in M1 will use this syntax natively.
- **Pin vs. range:** `freezed` (generator) **exact-pinned**; `freezed_annotation` (runtime) caret.
- **Compatibility issues:** In the analyzer cluster (§2.5). Generated-file formatting requires Dart 3.7+. A future 4.0 (currently dev) is a planned migration.
- **Upgrade strategy:** Bump `freezed` + `freezed_annotation` together with `build_runner`; regenerate and run the full suite.

#### json_serializable / json_annotation — 6.9.x / 4.9.x  *(introduced Milestone 1)*
- **Version rationale:** Generates DTO serialization for the Firestore data layer (ADR-002). Pairs natively with Freezed for `fromJson`/`toJson`.
- **Pin vs. range:** `json_serializable` (generator) **exact-pinned**; `json_annotation` (runtime) caret.
- **Compatibility issues:** 6.9.x requires `analyzer ^7.4.0` — a core member of the cluster (§2.5); a laggard here blocks the whole build.
- **Upgrade strategy:** Bump alongside the rest of the codegen cluster; regenerate; diff the generated serialization for unintended changes.

#### build_runner — 2.10.x
- **Version rationale:** The host that runs every generator (Riverpod, Hive, Freezed, json_serializable).
- **Pin vs. range:** **Exact-pinned** — a build_runner/`build` mismatch with the generators is a common, opaque failure.
- **Compatibility issues:** Tightly coupled to `build`/`source_gen` versions shared with the generators (§2.5).
- **Upgrade strategy:** Bump as part of the cluster, never alone; after upgrade run `dart run build_runner build --delete-conflicting-outputs` clean.

#### flutter_lints — 5.x
- **Version rationale:** Official baseline ruleset, layered under our stricter `analysis_options.yaml`.
- **Pin vs. range:** **Caret** (the deliberate exception in the tooling group — no build coupling, only style lints).
- **Compatibility issues:** None of consequence; a new major may introduce new warnings.
- **Upgrade strategy:** Adopt new majors opportunistically; treat any newly-surfaced warnings as a scheduled cleanup, run `dart fix --apply` to clear the mechanical ones.

#### mocktail — 1.0.x
- **Version rationale:** Null-safe mocking with **no code generation** (deliberately avoids adding another generator to the cluster), per the Testing Strategy.
- **Pin vs. range:** Caret (`^1.0.4`).
- **Compatibility issues:** None notable.
- **Upgrade strategy:** Routine caret.

#### equatable — 2.0.x · logger — 2.4.x · intl — 0.20.x
- **Version rationale:** Value equality for entities/failures; structured logging routed to Crashlytics in release; i18n/date/number formatting for the Arabic-first locale set.
- **Pin vs. range:** Caret for all three (low-risk utilities).
- **Compatibility issues:** `intl` versions are sometimes constrained by the Flutter SDK's pinned `intl`; if `pub get` complains, align `intl` to the version the SDK expects. (`equatable` is partly redundant with Freezed-generated equality — use Freezed for data classes, `equatable` for hand-written value objects and failures, to avoid two equality styles in the same layer.)
- **Upgrade strategy:** Routine caret; for `intl`, follow the SDK's constraint.

---

## 3. Best Practices

- **Commit the lock file for applications.** This is the difference between "we use caret ranges and hope" and "every checkout builds identically." It is the foundation the whole pinning philosophy (§2.1) rests on.
- **Treat code generators as a single coupled unit.** The analyzer cluster (§2.5) is the reason; bumping one generator without the others is the most common self-inflicted build break in modern Flutter projects.
- **Separate runtime constraints from tooling constraints.** Runtime libs benefit from caret flexibility; build tooling benefits from exact reproducibility. Using one policy for both is a mistake in either direction.
- **Pin the CI Flutter/Dart version explicitly.** "Latest stable" on a CI runner is a moving target; the team's local SDK and CI must be the same declared version (enforced in the CI/CD Strategy).
- **Verify native-side after Firebase bumps.** `flutter analyze` cannot see a broken iOS pod or Gradle conflict; FlutterFire breakage is frequently native-only.
- **Upgrade in batches behind a branch, gated by the full test suite.** Never `pub upgrade` directly on `main`.

---

## 4. Design Decisions

### Decision 1: Commit `pubspec.lock` (treat Himmah as an application)
- **Decision:** The lock file is version-controlled.
- **Reason:** Reproducible, identical dependency resolution across every developer machine and CI — the single highest-leverage practice for dependency stability.
- **Alternatives considered:** Gitignore the lock file (correct for *published libraries*, so as not to over-constrain downstream consumers) — rejected because Himmah is a leaf application with no downstream consumers; the library rationale doesn't apply.
- **Pros:** Deterministic builds; "works on my machine" largely eliminated; bisectable dependency history.
- **Cons:** Lock-file merge conflicts on dependency changes (minor, mechanical to resolve).
- **Trade-offs:** Occasional merge noise for guaranteed reproducibility — a strongly favorable trade for an app.
- **Long-term impact:** Every CI run and every onboarding `flutter pub get` is deterministic; dependency upgrades become explicit, reviewable lock-file diffs.

### Decision 2: Exact-pin the codegen/lint cluster; caret everything else
- **Decision:** `build_runner`, the `*_generator`s, `freezed`, `json_serializable`, `custom_lint`, `riverpod_lint` are exact-pinned; runtime libs use caret.
- **Reason:** The analyzer cluster (§2.5) makes an accidental single-package `pub upgrade` capable of breaking generation project-wide; exact pins force every such change to be deliberate.
- **Alternatives considered:** Caret everything and rely solely on the lock file (simpler, but a `pub upgrade` could still silently desynchronize the cluster); exact-pin *everything* including runtime libs (rejected — denies low-risk patch fixes to runtime libraries for no benefit the lock file doesn't already provide).
- **Pros:** Generation stability; conscious, reviewed toolchain upgrades; clear failure isolation.
- **Cons:** More frequent manual version bumps for the toolchain.
- **Trade-offs:** A little manual maintenance for a lot of build stability.
- **Long-term impact:** Toolchain upgrades become a small, predictable, batched chore instead of a random breakage.

### Decision 3: `hive_ce` over original `hive` (version-level consequence of ADR-005)
- **Decision:** Use the community edition and its generator.
- **Reason:** The original `hive_generator` is not analyzer-7.x compatible and cannot co-resolve with the rest of the cluster in 2026; `hive_ce` is the maintained drop-in.
- **Alternatives considered:** Original `hive` + `hive_generator` (rejected: breaks the build); Isar/Drift instead (out of scope — that is an ADR-level data-layer decision, deferred there).
- **Pros:** Keeps the Hive API and ADR-005 intent intact while remaining buildable.
- **Cons:** A community fork rather than the original package (mitigated by its active maintenance and API identity).
- **Trade-offs:** Fork-trust for build-compatibility — necessary and low-risk.
- **Long-term impact:** Local persistence stays on a maintained generator aligned with the modern toolchain.

### Decision 4: `flutter_lints` kept on a range while the rest of the tooling is exact-pinned
- **Decision:** Caret `flutter_lints`.
- **Reason:** It has no generator and no build-affecting analyzer coupling; it only changes which style lints fire.
- **Alternatives considered:** Exact-pin it for consistency with the other tooling (rejected — gains nothing, costs easy access to improved lint sets).
- **Pros/Cons/Trade-offs:** Effortless access to newer lints; the only cost is occasional new warnings to clear, which is healthy.
- **Long-term impact:** The lint baseline keeps improving with minimal ceremony.

---

## 5. Edge Cases

| Edge case | Handling |
|---|---|
| **Fresh `flutter pub get` resolves a newer Firebase major than the baseline** | Acceptable **iff** the entire FlutterFire suite moves to the same generation; update this document's baseline table in the same change. Mixed generations are rejected. |
| **`custom_lint`/`riverpod_lint` not yet compatible with a just-released Dart** | Known cluster lag (§2.5). Temporarily remove the lint host to unblock generation; restore when its compatible release lands. Document the temporary removal. |
| **Two branches bump dependencies → `pubspec.lock` merge conflict** | Resolve by re-running `flutter pub get` on the merged `pubspec.yaml` and committing the regenerated lock — never hand-merge lock-file version lines. |
| **A transitive dependency (not directly declared) introduces a breaking change** | Pin the transitive offender explicitly under a `dependency_overrides` block as a temporary, commented measure with a removal trigger; prefer waiting for an upstream fix. |
| **Generated-code diff churn appears in PRs** | Generated files are gitignored and regenerated in CI (per `.gitignore`), so they should not appear in diffs at all; if they do, a contributor has committed generated output — correct the `.gitignore` adherence rather than reviewing the diff. |
| **Contributor on an older stable Flutter than 3.44** | `flutter pub get` may fail the SDK floor or resolve differently; the CI's pinned Flutter version is authoritative — the contributor upgrades to match, they do not lower the floor. |
| **`intl` version conflict with the Flutter SDK's pinned `intl`** | Align the declared `intl` to the version the SDK expects; the SDK constraint wins. |
| **Dart 4.0 released** | The `<4.0.0` ceiling intentionally fails the build, forcing a deliberate evaluation rather than an automatic adoption. |

---

## 6. Risks

| Category | Risk | Mitigation |
|---|---|---|
| **Technical** | An incidental `pub upgrade` desynchronizes the analyzer cluster and breaks generation. | Exact pins on the cluster (§2.4); committed lock file; "upgrade in batches behind a branch" practice. |
| **Technical** | FlutterFire breaking native-SDK bump silently breaks an iOS/Android build that `analyze` passes. | Mandatory real-device build after any Firebase bump; suite-gated, batched upgrades. |
| **Product** | Toolchain churn steals time from feature work. | Deliberate, batched, scheduled upgrades — not continuous; `flutter_lints` is the only "upgrade whenever" package. |
| **Security** | A dependency ships a vulnerability and the pin delays the patch. | Periodic `flutter pub outdated` review on a cadence; security patches are an *expedited* batched upgrade, not a blocked one — pinning slows accidental upgrades, never required security fixes. |
| **Performance** | A minor dependency bump regresses startup/runtime against the NFRs. | Performance smoke (startup + dashboard load) is part of the post-upgrade gate (ties to the Testing Strategy's performance tests). |
| **Scalability** | Riverpod 4.0 (anticipated) forces a future migration across the entire provider layer. | Treated as a planned migration with its own branch and the migration guide; the cost is acknowledged now, not discovered later. |

---

## 7. Future Considerations

| Roadmap item | Stack-lock implication |
|---|---|
| **AI Coach (V2.0+)** | Adds AI/ML packages (e.g., a Firebase AI SDK or `tflite`). These will enter the baseline tables with their own pinning bucket when introduced; on-device ML packages may bring their own native-build and size constraints to evaluate. |
| **Web / Desktop** | Re-validate every package's platform support (some plugins are mobile-only). `flutter_secure_storage`, `connectivity_plus`, and FCM behave differently or require alternatives on web/desktop — a platform-support audit becomes a prerequisite, recorded here at that time. |
| **Smartwatch / wearables** | Companion targets may need a *reduced* dependency set; the baseline would gain a "wearable subset" annotation. |
| **Material/Cupertino decoupling (announced in 3.44, not yet shipped)** | When the standalone Material package ships, an `import` migration and a new direct dependency will be required; this is a tracked upgrade-watch item, not yet actionable. |
| **Dart 4.0 / Riverpod 4.0 / Freezed 4.0** | All three are anticipated. Each is a planned major migration with its own branch, migration guide, and full-suite gate — explicitly *not* routine bumps. |
| **Public API / Plugin Marketplace** | If any internal module is ever published as a package, *that module's* lock file is removed (library rule) while the application's remains — the two policies coexist. |

---

## 8. Dependencies

**Depends on:**
- `00_DOCUMENTATION_STANDARDS.md` — structure.
- `01_ARCHITECTURE_DECISION_RECORD.md` — every package's *selection* rationale (ADR-001 to ADR-010); this document fixes *versions* for those already-decided choices.
- `02_SYSTEM_ARCHITECTURE_DOCUMENT.md` — the layers and flows these packages implement (e.g., the Sync Flow that `connectivity_plus` + `cloud_firestore` + `hive_ce` realize).

**Will be referenced by:**
- **`pubspec.yaml`** (Milestone 0, Task 1) — must be reconciled to this baseline on approval; specifically, the codegen/lint constraints change from caret to exact pins, and Freezed/json_serializable are added when Milestone 1 introduces entities and DTOs.
- **CI/CD Strategy (architecture doc 10)** — pins the runner's Flutter/Dart versions to match §2.2 and runs the cluster generation step.
- **Testing Strategy (architecture doc 9)** — the post-upgrade verification gate (analyze + suite + performance smoke) referenced throughout §3–§6.
- **Software Requirements Specification** — references these exact versions rather than restating them.

**Reconciliation note for Task 1:** the `pubspec.yaml` already delivered uses caret constraints for the codegen/lint tools. On approval of this lock, those become exact pins (target versions in §2.4, exact patches confirmed from the first `pubspec.lock`), and `pubspec.lock` is committed. No runtime-dependency constraints change.

---

## 9. Review Checklist

```
☑ Complete
☑ Consistent with PRD
☑ Consistent with prior architecture documents (ADR, System Architecture)
☑ Scalable — N/A (governs dependencies, not a runtime system component)
☑ Secure (encrypted-storage and credential packages baselined; security-patch carve-out in Risks)
☑ Offline-first compliant (Hive CE + connectivity_plus baselined per ADR-010)
☑ Firebase compatible (suite-generation rule defined)
☑ Flutter best practices followed (lock-file + pinning policy)
☑ Ready for implementation
```

---

## 10. Approval Status

**Status:** Approved

**New Terms Introduced:** `analyzer compatibility cluster`, `codegen/lint toolchain` (as a pinning bucket), `pinning bucket` — flagged for the PRD Glossary on approval.

**Two items awaiting your confirmation (carried from Task 1):**
1. The `hive_ce` decision (vs. original `hive`) — formalized here as Design Decision 3.
2. On approval, I will reconcile `pubspec.yaml` to this baseline (exact-pin the codegen/lint cluster, add Freezed/json_serializable in M1, commit `pubspec.lock`) before we resume Task 1.

---

*This document is the authoritative dependency baseline. Any version change — even a patch to an exact-pinned package — is made here first (as a versioned revision) and then in `pubspec.yaml`, never the reverse.*

**Revision History:** 1.0 (June 28, 2026) — initial baseline (as NIYAH), approved by Founder. · 1.1 (July 3, 2026) — project rebrand to Himmah (هِمّة); naming only, zero dependency or policy changes.
· 1.2 (July 3, 2026) — Task 5 activation per roadmap reorder (entities moved into M0): runtime `uuid ^4.5.0` added (UUIDv7 client-generated IDs, Database Architecture §2.2); `freezed_annotation ^3.0.0` (runtime) + `freezed` (exact-pin bucket, target 3.2.5) activated per §2.4; `json_serializable`/`json_annotation` remain queued for Task 7 (DTOs).
· 1.5 (July 7, 2026) — Task 7 activation as scheduled (rev 1.2): runtime `json_annotation ^4.9.0`; `json_serializable` joins the exact-pin codegen bucket; runtime `collection ^1.18.0` (deep equality for sync deltas).

· 1.6 (July 14, 2026) — **analyzer-cluster resolution (first real `pub get`)**. The predicted §2.5 failure occurred: `freezed >=3.2.5` requires `analyzer >=9.0.0` while `riverpod_generator ^3.0.0` caps it at `<9.0.0`. Resolved by moving the cluster **up** to the analyzer-9 generation, not by downgrading:
  - `riverpod_generator` 3.x → **^4.0.0** (4.0.1+ depends on `analyzer ^9.0.0`); `riverpod_annotation` 3.x → **^4.0.0** (version-locked to the generator). The Riverpod **runtime stays on 3.x** (`flutter_riverpod ^3.3.2`) — ADR-003/ADR-009 unaffected.
  - `json_serializable` ^6.9.0 → **^6.11.3** (analyzer 9 line; required for co-resolution with freezed 3.2.5).
  - `freezed` stays **^3.2.5** — no downgrade, no entity-code changes.
  - **Removed `hive_ce_generator`** — dead dependency: zero `@HiveType` annotations exist; all 7 TypeAdapters are hand-written (Task 7). It was an unused cluster member and a pure conflict source. `hive_ce` **runtime** is unchanged (ADR-005 intact).
  - **Removed `custom_lint` + `riverpod_lint` from pubspec** — `riverpod_lint` migrated to Dart's `analysis_server_plugin` system and is configured in `analysis_options.yaml`, so it no longer participates in pubspec version solving at all. It is re-introduced in Milestone 1, when the first Riverpod providers exist for it to lint. The `analyzer: plugins: [custom_lint]` entry was removed from `analysis_options.yaml` accordingly.
  - **Dart floor raised `>=3.8.0` → `>=3.9.0`**: analyzer 9 is unavailable to older SDKs, so a 3.8 floor was an unkeepable promise. No practical cost (Flutter 3.44 ships Dart 3.12).
  
  **Resulting cluster (all on analyzer 9.x):** `build_runner ^2.10.0`, `freezed ^3.2.5`, `json_serializable ^6.11.3`, `riverpod_generator ^4.0.0`. Zero source-code changes required — no `@riverpod` or `@HiveType` annotations exist yet, and Freezed-3 syntax is unchanged.

· 1.7 (July 15, 2026) — **const-constructor policy (analyzer-12 enforcement)**. Dart requires assert conditions in `const` constructors to be *potentially constant expressions*; analyzer 12 enforces this at the **declaration site of the generated `*.freezed.dart` classes**, where Freezed copies every `@Assert`. Method calls (`.trim()`, `.every()`, `.contains()`, `.compareTo()`), property access (`.isNotEmpty`, `.length`, `[i]`) and null-assert `!` are not potentially constant. **Codebase law adopted:** a Freezed factory carrying any such invariant is declared **non-const**; `const` is reserved for factories that are assert-free or purely comparison-asserted. Applied to 20 factories (19 aggregates + `Recurrence.weekly`); kept `const`: `SyncMeta`, `Result` variants, `GoalMetricStrategy` (all 9), `Recurrence` (5 of 6 variants), `Streak`, `HabitLog`, `KpiDaily`, `JournalEntry`, all 4 domain events. **Zero semantic change:** these constructors were never const-invocable (their asserts made every `const X(...)` call site an error already — the test suite was cleansed of such call sites in the previous fix round); every domain invariant remains enforced at construction, now as runtime asserts. Domain v1.0 shape, fields, and behavior untouched — this is an annotation-level compile fix mandated by the toolchain, per the Founder's directive of July 15.
