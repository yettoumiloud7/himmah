/// Data-layer exceptions for Himmah.
///
/// Data sources (Hive, Firestore, Firebase Auth, platform channels) throw
/// these; repository implementations catch them at the layer boundary and
/// convert them to domain [Failure]s — typically via `Result.guard`, which
/// delegates to `mapExceptionToFailure`. **No `AppException` may escape the
/// data layer** (ADR-006; System Architecture §2.11).
///
/// The hierarchy is `sealed` so the exception→failure mapper is
/// compiler-verified exhaustive: adding a subtype here without extending the
/// mapper is a compile error, not a silent gap.
library;

/// Base type for all data-layer exceptions.
sealed class AppException implements Exception {
  /// Creates an exception with a developer-facing [message] and optional
  /// diagnostics ([cause], [stackTrace]).
  const AppException(this.message, {this.cause, this.stackTrace});

  /// Developer-facing description. Never rendered to users.
  final String message;

  /// The lower-level error that triggered this exception, when one exists
  /// (e.g. the original `FirebaseException`).
  final Object? cause;

  /// Stack trace captured at the original throw site, when available.
  final StackTrace? stackTrace;

  @override
  String toString() => '$runtimeType: $message';
}

/// Connectivity-level problem: no route, timeout, interrupted transfer.
final class NetworkException extends AppException {
  /// Creates a network exception.
  const NetworkException(super.message, {super.cause, super.stackTrace});
}

/// The backend answered with an error (Firestore/HTTP-level failure).
final class ServerException extends AppException {
  /// Creates a server exception, optionally with the backend's error [code].
  const ServerException(
    super.message, {
    this.code,
    super.cause,
    super.stackTrace,
  });

  /// Machine-readable backend error code, propagated to [ServerFailure.code].
  final String? code;
}

/// Authentication problem (invalid credentials, expired session, …).
final class AuthException extends AppException {
  /// Creates an auth exception, optionally with the provider's error [code].
  const AuthException(
    super.message, {
    this.code,
    super.cause,
    super.stackTrace,
  });

  /// Machine-readable auth error code (e.g. Firebase's `wrong-password`),
  /// propagated to [AuthFailure.code].
  final String? code;
}

/// Local persistence problem (corrupt/unreadable Hive box, disk full, …).
final class StorageException extends AppException {
  /// Creates a storage exception.
  const StorageException(super.message, {super.cause, super.stackTrace});
}

/// Input rejected by data-layer validation.
final class ValidationException extends AppException {
  /// Creates a validation exception, optionally with per-field errors.
  const ValidationException(
    super.message, {
    this.fieldErrors = const {},
    super.cause,
    super.stackTrace,
  });

  /// Per-field validation errors, propagated to
  /// [ValidationFailure.fieldErrors].
  final Map<String, String> fieldErrors;
}

/// A sync conflict that requires surfacing (System Architecture §2.7's
/// "high-stakes fields") rather than silent last-write-wins resolution.
final class SyncConflictException extends AppException {
  /// Creates a sync-conflict exception identifying the conflicted entity.
  const SyncConflictException(
    super.message, {
    this.entityType,
    this.entityId,
    super.cause,
    super.stackTrace,
  });

  /// Domain type of the conflicted entity (e.g. `goal`).
  final String? entityType;

  /// Identifier of the conflicted entity.
  final String? entityId;
}

/// An OS-level permission was denied or is unavailable.
final class PermissionException extends AppException {
  /// Creates a permission exception for the named [permission].
  const PermissionException(
    super.message, {
    this.permission,
    super.cause,
    super.stackTrace,
  });

  /// The permission concerned (e.g. `notifications`, `biometrics`).
  final String? permission;
}
