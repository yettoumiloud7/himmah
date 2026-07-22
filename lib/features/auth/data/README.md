# `auth/data/` — Authentication Data Layer

Concrete implementations and all I/O for authentication. This layer may import `firebase_auth`, `hive_ce`, and the infrastructure `core/` packages. It implements the interfaces declared in `../domain/repositories/`.

| Folder | Contains |
|---|---|
| `datasources/` | The remote source over `FirebaseAuth` and the local source over the encrypted Hive box (cached session). Data sources are **private to the feature** — only the repository implementation uses them. |
| `models/` | DTOs mapping between external shapes and domain entities (e.g. Firebase user ↔ domain user), with `fromJson`/`toJson` and Hive mappers. |
| `repositories/` | The repository **implementations** (e.g. `AuthRepositoryImpl`) that satisfy the domain interface and own the offline-first behavior described in System Architecture §2.5–2.6. |
