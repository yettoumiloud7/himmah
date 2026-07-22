import 'package:himmah/core/error/exception_mapper.dart';

/// Stream-side of the error contract: repository watch streams emit
/// **`Failure` error events** (repository conventions, `GoalRepository`),
/// produced through the same single mapper commands use.
extension FailureStream<T> on Stream<T> {
  /// Re-emits this stream with any error converted to a domain `Failure`
  /// (forwarded as a stream error event — never thrown, keeping
  /// `only_throw_errors` intact). The stream closes after the first
  /// failure: storage errors on an open box are not transient.
  Stream<T> mapErrorsToFailures() async* {
    try {
      await for (final value in this) {
        yield value;
      }
    } catch (error, stackTrace) {
      yield* Stream<T>.error(
        mapExceptionToFailure(error, stackTrace),
        stackTrace,
      );
    }
  }
}
