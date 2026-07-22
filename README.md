# هِمّة | Himmah

> **هِمّة... كل يوم خطوة نحو أفضل نسخة منك.**
> *Himmah — Every day, one step closer to your best self.*

A personal life operating system — integrating Islamic worship, habits, learning, health, career, and shared accountability into one measurable, offline-first platform. *Himmah* (هِمّة) means determination, discipline, and the ambition to improve every single day.

**Status:** Milestone 0 (Foundation) — in progress
**Platforms:** Android 10+ · iOS 16+ (Web / Desktop on the future roadmap)

## Brand

| Element | Value |
|---|---|
| App display name | هِمّة (Arabic UIs) · Himmah (Latin UIs) |
| Dart package | `himmah` |
| Primary colors | Gold `#C7A55A` · Dark Blue `#1E426B` · White `#FAFAFA` |
| Brand values | Determination · Consistency · Growth · Purpose · Discipline · Excellence |
| Brand personality | Modern · Premium · Minimal · Calm · Inspirational · Trustworthy |
| Identity | Premium, modern, Islamic · Arabic-first · RTL-native · Material 3 |

**Design philosophy:** every screen must feel **elegant and motivating rather than playful**. The UI emphasizes progress, focus, discipline, and personal growth. All UI components, icons, illustrations, colors, typography, animations, and micro-interactions follow the Himmah identity — this philosophy governs the design tokens (Milestone 0, Task 4) and every screen built thereafter.

> Platform artifacts that do not exist yet (Android/iOS folders, `MaterialApp` title, splash screen, launcher icons) adopt this brand at the task that creates them — this table is their source of truth.

---

## What this is

Himmah transforms long-term goals into consistent daily action. It is not a habit tracker with a prayer feature bolted on — worship, discipline, learning, health, productivity, and relationships are all first-class dimensions, scored together into a single **Life Score**, with a shared-accountability system designed for couples.

The product requirements, architecture, and design decisions are documented separately (see [Documentation](#documentation)). This README covers **building and running the code**.

---

## Tech stack

The rationale for every choice below is recorded in the Architecture Decision Record. This is a summary, not a justification.

| Concern | Choice |
|---|---|
| Framework | Flutter 3.44+ (Dart 3.x), Material 3 |
| State management & DI | Riverpod 3.x (with code generation) |
| Navigation | go_router 14.x (`StatefulShellRoute`) |
| Local / offline-first store | Hive CE (encrypted) |
| Backend | Firebase (Auth, Firestore, Storage, FCM, Crashlytics, Analytics, Remote Config) |
| Architecture | Clean Architecture · Feature-First · Repository Pattern |

---

## Prerequisites

- **Flutter SDK 3.44.0 or newer** on the stable channel — verify with `flutter --version`.
- A configured iOS and/or Android toolchain — verify with `flutter doctor` (resolve every reported issue before continuing).
- A **Firebase project** with the FlutterFire CLI configured (see [Firebase setup](#firebase-setup)).

---

## Getting started

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Generate code (Riverpod providers, Hive adapters).
#    Required after any change to an annotated/generated file.
dart run build_runner build --delete-conflicting-outputs

# 3. Verify the project is healthy — this MUST report zero issues.
flutter analyze

# 4. Run the test suite.
flutter test

# 5. Launch on a connected device or emulator.
flutter run
```

> **Code generation tip:** during active development, run the generator in watch mode in a separate terminal so providers and adapters regenerate on save:
> ```bash
> dart run build_runner watch --delete-conflicting-outputs
> ```

### Riverpod-specific analysis

Riverpod ships its own lint rules and code assists via `custom_lint`. Run them with:

```bash
dart run custom_lint
```

---

## Firebase setup

This repository does not assume a specific Firebase project. To wire your own:

```bash
# Install the CLIs (one-time)
dart pub global activate flutterfire_cli
npm install -g firebase-tools

# Authenticate and generate platform config + lib/firebase_options.dart
firebase login
flutterfire configure
```

`flutterfire configure` produces `lib/firebase_options.dart` and the platform files
(`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`). See
`.gitignore` for the policy on committing these during private development versus
distributing them out-of-band if the repository becomes public.

---

## Project structure

The codebase is **Feature-First**: each feature owns its full Clean Architecture stack
(presentation / domain / data), with shared building blocks under `core/`. The complete
directory layout and the responsibility of every folder are documented in the Folder
Structure document and established in code in Milestone 0, Task 2.

---

## Quality bar

This project holds a strict, production-grade standard, enforced mechanically:

- `flutter analyze` must report **zero issues** (strict lints — see `analysis_options.yaml`).
- All work is covered by tests appropriate to its layer (unit / widget / integration).
- CI runs analyze + tests + build on every pull request (see the CI/CD workflow).
- No placeholder code is merged where a real implementation is possible.

---

## Documentation

The full planning and architecture set (produced before implementation) lives outside
the codebase and is the source of truth for *why* the system is built the way it is:

1. Documentation Standards
2. Product Requirements Document (PRD)
3. Architecture Decision Record (ADR)
4. System Architecture Document
5. *(Database Design, ERD, Design System, Navigation, State Management, Folder Structure, Testing, CI/CD — as the project progresses)*

When code and a document disagree, that is a defect in one of them — reconcile, don't guess.

---

## License

Proprietary — all rights reserved. Not for redistribution during the private development phase.
