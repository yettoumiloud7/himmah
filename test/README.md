# `test/` — Test Suite

The test tree **mirrors `lib/`**: a file at `lib/features/goals/domain/usecases/complete_goal.dart` is tested at `test/features/goals/domain/usecases/complete_goal_test.dart`. The authoritative testing approach — coverage targets, golden tests, performance and security tests — is defined in the Testing Strategy document; this folder establishes the layout only.

| Folder | Contains |
|---|---|
| `core/` | Tests for the shared foundation in `lib/core/` (error types, sync engine, utils, …). |
| `features/` | Tests mirroring each feature's `domain/`, `data/`, and `presentation/` layers. Domain → pure unit tests; data → repository tests with mocked data sources (plus Firestore Security Rules tests via the emulator); presentation → notifier and widget tests using Riverpod `ProviderContainer` overrides. |
| `helpers/` | Shared test utilities: fixtures, fakes, `mocktail` mocks, and the `ProviderContainer` harness reused across suites. |

End-to-end tests live in the top-level `integration_test/` directory (using the `integration_test` package), not here.
