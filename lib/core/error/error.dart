/// Himmah's core error-handling module.
///
/// Import this barrel to get the full contract in one line:
///
/// ```dart
/// import 'package:himmah/core/error/error.dart';
/// ```
///
/// - `Failure` hierarchy — the domain layer's error vocabulary.
/// - `AppException` hierarchy — the data layer's throwable vocabulary.
/// - `mapExceptionToFailure` — the single conversion point between them.
/// - `Result<T>` / `FutureResult<T>` — the domain's return contract.
library;

export 'package:himmah/core/error/exception_mapper.dart';
export 'package:himmah/core/error/exceptions.dart';
export 'package:himmah/core/error/failure_streams.dart';
export 'package:himmah/core/error/failures.dart';
export 'package:himmah/core/error/result.dart';
