# `auth/presentation/` — Authentication Presentation Layer

UI and state for authentication. Widgets are deliberately "dumb": they read state from notifiers and invoke use cases through providers, holding no business logic themselves (ADR-006, System Architecture §2.2).

| Folder | Contains |
|---|---|
| `providers/` | Riverpod notifiers / `AsyncNotifier`s acting as ViewModels, wired to use cases via DI (ADR-003/009). |
| `screens/` | Full, routable screens registered with GoRouter (login, register, forgot-password, biometric setup, …). |
| `widgets/` | Auth-local widgets used only within this feature (e.g. the credential form). Anything reused across features belongs in `core/widgets/` instead. |
