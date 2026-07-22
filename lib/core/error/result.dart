import 'package:himmah/core/error/exception_mapper.dart';
import 'package:himmah/core/error/failures.dart';

/// Shorthand for the asynchronous form every repository method returns.
typedef FutureResult<T> = Future<Result<T>>;

/// The outcome of a fallible operation: either [Success] with a value or
/// [Failed] with a [Failure].
///
/// This is the domain layer's return contract (ADR-006): use cases and
/// repository interfaces return `Result<T>` / [FutureResult] instead of
/// throwing, so error handling is explicit, typed, and impossible to forget
/// at compile time.
///
/// Being `sealed`, results work natively with Dart 3 pattern matching and
/// the compiler enforces that both cases are handled:
///
/// ```dart
/// final result = await signIn(email: email, password: password);
/// return switch (result) {
///   Success(:final value) => HomeRoute(user: value),
///   Failed(:final failure) => LoginError(failure),
/// };
/// ```
///
/// For repository implementations, prefer [Result.guard] /
/// [Result.guardSync] over hand-written `try/catch`: they funnel every
/// thrown object through `mapExceptionToFailure`, keeping the exception→
/// failure conversion consistent across the entire data layer
/// (System Architecture §2.5, §2.11).
sealed class Result<T> {
  const Result();

  /// Creates a successful result carrying [value].
  const factory Result.success(T value) = Success<T>;

  /// Creates a failed result carrying [failure].
  const factory Result.failure(Failure failure) = Failed<T>;

  /// Runs [body], returning [Success] with its value, or [Failed] with the
  /// mapped [Failure] if it throws.
  ///
  /// This is the repository workhorse:
  ///
  /// ```dart
  /// @override
  /// FutureResult<UserEntity> signIn(Credentials c) =>
  ///     Result.guard(() => _remote.signIn(c));
  /// ```
  static FutureResult<T> guard<T>(Future<T> Function() body) async {
    try {
      return Success<T>(await body());
    } catch (error, stackTrace) {
      return Failed<T>(mapExceptionToFailure(error, stackTrace));
    }
  }

  /// Synchronous variant of [guard].
  static Result<T> guardSync<T>(T Function() body) {
    try {
      return Success<T>(body());
    } catch (error, stackTrace) {
      return Failed<T>(mapExceptionToFailure(error, stackTrace));
    }
  }

  /// Whether this result is a [Success].
  bool get isSuccess => this is Success<T>;

  /// Whether this result is a [Failed].
  bool get isFailure => this is Failed<T>;

  /// The success value, or `null` if this is a [Failed].
  T? get valueOrNull => switch (this) {
        Success<T>(:final value) => value,
        Failed<T>() => null,
      };

  /// The failure, or `null` if this is a [Success].
  Failure? get failureOrNull => switch (this) {
        Success<T>() => null,
        Failed<T>(:final failure) => failure,
      };

  /// Reduces both cases to a single value of type [R].
  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(Failure failure) onFailure,
  }) =>
      switch (this) {
        Success<T>(:final value) => onSuccess(value),
        Failed<T>(:final failure) => onFailure(failure),
      };

  /// Transforms the success value with [transform]; a [Failed] passes
  /// through unchanged (carrying the same [Failure]).
  Result<R> map<R>(R Function(T value) transform) => switch (this) {
        Success<T>(:final value) => Success<R>(transform(value)),
        Failed<T>(:final failure) => Failed<R>(failure),
      };

  /// Chains another fallible operation on the success value; a [Failed]
  /// short-circuits, passing its [Failure] through.
  Result<R> flatMap<R>(Result<R> Function(T value) transform) =>
      switch (this) {
        Success<T>(:final value) => transform(value),
        Failed<T>(:final failure) => Failed<R>(failure),
      };

  /// The success value, or the result of [orElse] applied to the failure.
  T getOrElse(T Function(Failure failure) orElse) => switch (this) {
        Success<T>(:final value) => value,
        Failed<T>(:final failure) => orElse(failure),
      };

  /// Runs [action] if this is a [Success]; returns `this` for chaining.
  Result<T> onSuccess(void Function(T value) action) {
    if (this case Success<T>(:final value)) {
      action(value);
    }
    return this;
  }

  /// Runs [action] if this is a [Failed]; returns `this` for chaining.
  Result<T> onFailure(void Function(Failure failure) action) {
    if (this case Failed<T>(:final failure)) {
      action(failure);
    }
    return this;
  }
}

/// A successful [Result] carrying [value].
final class Success<T> extends Result<T> {
  /// Creates a successful result.
  const Success(this.value);

  /// The value produced by the operation.
  final T value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Success<T> &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => Object.hash(runtimeType, value);

  @override
  String toString() => 'Success<$T>($value)';
}

/// A failed [Result] carrying [failure].
final class Failed<T> extends Result<T> {
  /// Creates a failed result.
  const Failed(this.failure);

  /// The domain failure describing what went wrong.
  final Failure failure;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Failed<T> &&
          runtimeType == other.runtimeType &&
          failure == other.failure;

  @override
  int get hashCode => Object.hash(runtimeType, failure);

  @override
  String toString() => 'Failed<$T>($failure)';
}
