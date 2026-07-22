import 'package:equatable/equatable.dart';

/// The domain layer's error vocabulary.
///
/// A [Failure] is the *domain-safe* representation of anything that went
/// wrong. Repositories catch data-layer exceptions (see `exceptions.dart`)
/// and return failures inside a `Result` — exceptions never cross the
/// domain boundary (ADR-006; System Architecture §2.11).
///
/// The subtypes below map 1:1 to the error categories defined in
/// System Architecture §2.11:
///
/// | §2.11 category            | Failure type            |
/// |---------------------------|-------------------------|
/// | Network                   | [NetworkFailure]        |
/// | Backend / API response    | [ServerFailure]         |
/// | Authentication            | [AuthFailure]           |
/// | Data / Validation         | [ValidationFailure]     |
/// | Sync conflict             | [SyncConflictFailure]   |
/// | Permission (OS-level)     | [PermissionFailure]     |
/// | Storage (disk / Hive box) | [StorageFailure]        |
/// | Unknown / fatal           | [UnknownFailure]        |
///
/// ## Localization contract
/// [message] is **developer-facing** (logs, Crashlytics, debugging). It must
/// never be rendered to the user verbatim: the presentation layer maps
/// failure *types* (and machine-readable fields such as [AuthFailure.code])
/// to localized strings — Arabic-first, per the PRD's localization
/// requirements. This keeps hardcoded English out of the UI by construction.
sealed class Failure extends Equatable {
  /// Creates a failure with a developer-facing [message] and optional
  /// diagnostics ([cause], [stackTrace]).
  const Failure({required this.message, this.cause, this.stackTrace});

  /// Developer-facing description of what went wrong. Never shown to users.
  final String message;

  /// The underlying error that produced this failure, when one exists.
  ///
  /// Diagnostic only — deliberately **excluded from equality** (two failures
  /// describing the same condition are equal even if their causes are
  /// distinct object instances).
  final Object? cause;

  /// Stack trace captured where the underlying error occurred, for logging
  /// and Crashlytics. Diagnostic only — excluded from equality.
  final StackTrace? stackTrace;

  @override
  List<Object?> get props => [message];

  @override
  bool get stringify => true;
}

/// Connectivity-level problems: no route to the network, timeouts,
/// interrupted transfers (§2.11 "Network").
final class NetworkFailure extends Failure {
  /// Creates a network failure.
  const NetworkFailure({
    super.message = 'A network error occurred.',
    super.cause,
    super.stackTrace,
  });
}

/// The backend accepted the connection but answered with an error
/// (Firestore/Firebase error responses, HTTP-level failures).
final class ServerFailure extends Failure {
  /// Creates a server failure, optionally carrying the backend's
  /// machine-readable error [code].
  const ServerFailure({
    super.message = 'The server reported an error.',
    this.code,
    super.cause,
    super.stackTrace,
  });

  /// Machine-readable backend error code (e.g. a Firestore error code),
  /// used by the presentation layer to select a precise localized message.
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

/// Authentication problems: invalid credentials, expired/revoked sessions,
/// locked accounts (§2.11 "Authentication").
final class AuthFailure extends Failure {
  /// Creates an authentication failure, optionally carrying the provider's
  /// machine-readable error [code].
  const AuthFailure({
    super.message = 'Authentication failed.',
    this.code,
    super.cause,
    super.stackTrace,
  });

  /// Machine-readable auth error code (e.g. a Firebase Auth code such as
  /// `wrong-password`), used to select a precise localized message.
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

/// Input that failed domain validation (§2.11 "Data / Validation").
final class ValidationFailure extends Failure {
  /// Creates a validation failure, optionally carrying per-field errors.
  const ValidationFailure({
    super.message = 'Validation failed.',
    this.fieldErrors = const {},
    super.cause,
    super.stackTrace,
  });

  /// Per-field validation errors, keyed by field name. Values are
  /// developer-facing; the presentation layer localizes per field key.
  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [message, fieldErrors];
}

/// Local persistence problems: a corrupt or unreadable Hive box, disk full,
/// failed local writes (§2.11 "Storage"; ADR-005).
final class StorageFailure extends Failure {
  /// Creates a storage failure.
  const StorageFailure({
    super.message = 'A local storage error occurred.',
    super.cause,
    super.stackTrace,
  });
}

/// A synchronization conflict that could not be resolved silently — reserved
/// for the "high-stakes fields" defined in System Architecture §2.7 / §4
/// (goal visibility, sharing, ownership).
final class SyncConflictFailure extends Failure {
  /// Creates a sync-conflict failure identifying the conflicted entity.
  const SyncConflictFailure({
    super.message = 'A synchronization conflict occurred.',
    this.entityType,
    this.entityId,
    super.cause,
    super.stackTrace,
  });

  /// Domain type of the conflicted entity (e.g. `goal`).
  final String? entityType;

  /// Identifier of the conflicted entity.
  final String? entityId;

  @override
  List<Object?> get props => [message, entityType, entityId];
}

/// An OS-level permission was denied or is unavailable
/// (§2.11 "Permission") — e.g. notifications, biometrics, location.
final class PermissionFailure extends Failure {
  /// Creates a permission failure for the named [permission].
  const PermissionFailure({
    super.message = 'A required permission was not granted.',
    this.permission,
    super.cause,
    super.stackTrace,
  });

  /// The permission concerned (e.g. `notifications`, `location`).
  final String? permission;

  @override
  List<Object?> get props => [message, permission];
}

/// Anything that does not fit a known category (§2.11 "Unknown / fatal").
/// The mapper's fallback — reaching it in logs is a signal that a more
/// specific exception type should be introduced.
final class UnknownFailure extends Failure {
  /// Creates an unknown failure.
  const UnknownFailure({
    super.message = 'An unexpected error occurred.',
    super.cause,
    super.stackTrace,
  });
}
