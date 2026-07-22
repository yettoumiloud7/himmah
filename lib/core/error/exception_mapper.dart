import 'package:himmah/core/error/exceptions.dart';
import 'package:himmah/core/error/failures.dart';

/// Converts any thrown object into the appropriate domain [Failure].
///
/// This is the **single conversion point** between the data layer's
/// exception vocabulary and the domain layer's failure vocabulary
/// (System Architecture §2.11). Repositories should not hand-write
/// `try/catch` mapping logic — they call `Result.guard`, which delegates
/// here, so the mapping stays consistent across all ~20 repositories.
///
/// Because [AppException] is `sealed`, the inner `switch` is
/// compiler-verified exhaustive: introducing a new exception subtype
/// without extending this mapper fails compilation instead of silently
/// degrading to [UnknownFailure].
///
/// [stackTrace] — the trace captured at the catch site — takes precedence
/// over any trace the exception itself carries; anything that is not an
/// [AppException] (a platform error, an [Error], a third-party exception)
/// maps to [UnknownFailure] with the original object preserved as
/// [Failure.cause].
Failure mapExceptionToFailure(Object error, [StackTrace? stackTrace]) {
  if (error is AppException) {
    final trace = stackTrace ?? error.stackTrace;
    return switch (error) {
      NetworkException(:final message, :final cause) => NetworkFailure(
          message: message,
          cause: cause ?? error,
          stackTrace: trace,
        ),
      ServerException(:final message, :final code, :final cause) =>
        ServerFailure(
          message: message,
          code: code,
          cause: cause ?? error,
          stackTrace: trace,
        ),
      AuthException(:final message, :final code, :final cause) => AuthFailure(
          message: message,
          code: code,
          cause: cause ?? error,
          stackTrace: trace,
        ),
      StorageException(:final message, :final cause) => StorageFailure(
          message: message,
          cause: cause ?? error,
          stackTrace: trace,
        ),
      ValidationException(:final message, :final fieldErrors, :final cause) =>
        ValidationFailure(
          message: message,
          fieldErrors: fieldErrors,
          cause: cause ?? error,
          stackTrace: trace,
        ),
      SyncConflictException(
        :final message,
        :final entityType,
        :final entityId,
        :final cause,
      ) =>
        SyncConflictFailure(
          message: message,
          entityType: entityType,
          entityId: entityId,
          cause: cause ?? error,
          stackTrace: trace,
        ),
      PermissionException(:final message, :final permission, :final cause) =>
        PermissionFailure(
          message: message,
          permission: permission,
          cause: cause ?? error,
          stackTrace: trace,
        ),
    };
  }
  return UnknownFailure(
    message: error.toString(),
    cause: error,
    stackTrace: stackTrace,
  );
}
