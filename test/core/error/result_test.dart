import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/error/exceptions.dart';
import 'package:himmah/core/error/failures.dart';
import 'package:himmah/core/error/result.dart';

void main() {
  group('Construction & inspection', () {
    test('Result.success creates a Success carrying the value', () {
      const Result<int> result = Result.success(42);

      expect(result, isA<Success<int>>());
      expect(result.isSuccess, isTrue);
      expect(result.isFailure, isFalse);
      expect(result.valueOrNull, 42);
      expect(result.failureOrNull, isNull);
    });

    test('Result.failure creates a Failed carrying the failure', () {
      const Result<int> result = Result.failure(NetworkFailure());

      expect(result, isA<Failed<int>>());
      expect(result.isFailure, isTrue);
      expect(result.isSuccess, isFalse);
      expect(result.valueOrNull, isNull);
      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    test('results work with Dart 3 exhaustive pattern matching', () {
      const Result<int> result = Success(7);

      final description = switch (result) {
        Success(:final value) => 'value:$value',
        Failed(:final failure) => 'failure:${failure.message}',
      };

      expect(description, 'value:7');
    });
  });

  group('fold', () {
    test('invokes onSuccess for a Success', () {
      const Result<int> result = Success(3);

      final folded = result.fold(
        onSuccess: (value) => 'ok:$value',
        onFailure: (failure) => 'err:${failure.message}',
      );

      expect(folded, 'ok:3');
    });

    test('invokes onFailure for a Failed', () {
      const Result<int> result = Failed(AuthFailure(message: 'denied'));

      final folded = result.fold(
        onSuccess: (value) => 'ok:$value',
        onFailure: (failure) => 'err:${failure.message}',
      );

      expect(folded, 'err:denied');
    });
  });

  group('map', () {
    test('transforms the value of a Success', () {
      const Result<int> result = Success(21);

      final mapped = result.map((value) => value * 2);

      expect(mapped, const Success<int>(42));
    });

    test('passes a Failed through carrying the same failure instance', () {
      const failure = StorageFailure(message: 'box corrupt');
      const Result<int> result = Failed(failure);

      final mapped = result.map((value) => value.toString());

      expect(mapped, isA<Failed<String>>());
      expect(mapped.failureOrNull, same(failure));
    });
  });

  group('flatMap', () {
    test('chains into a new Success', () {
      const Result<int> result = Success(5);

      final chained = result.flatMap((value) => Success<String>('v$value'));

      expect(chained, const Success<String>('v5'));
    });

    test('chains into a new Failed produced by the transform', () {
      const Result<int> result = Success(5);

      final chained = result.flatMap<String>(
        (value) => const Failed(ValidationFailure(message: 'too small')),
      );

      expect(chained.failureOrNull, isA<ValidationFailure>());
    });

    test('short-circuits on Failed without invoking the transform', () {
      const failure = NetworkFailure();
      const Result<int> result = Failed(failure);
      var invoked = false;

      final chained = result.flatMap<String>((value) {
        invoked = true;
        return Success('v$value');
      });

      expect(invoked, isFalse);
      expect(chained.failureOrNull, same(failure));
    });
  });

  group('getOrElse', () {
    test('returns the value for a Success', () {
      const Result<int> result = Success(9);

      expect(result.getOrElse((failure) => -1), 9);
    });

    test('returns the fallback computed from the failure for a Failed', () {
      const Result<int> result = Failed(NetworkFailure(message: 'offline'));

      final value = result.getOrElse((failure) => failure.message.length);

      expect(value, 'offline'.length);
    });
  });

  group('Side-effect chaining', () {
    test('onSuccess runs the action and returns the same instance', () {
      const Result<int> result = Success(4);
      final captured = <int>[];

      final chained = result.onSuccess(captured.add);

      expect(captured, [4]);
      expect(identical(chained, result), isTrue);
    });

    test('onSuccess is a no-op for a Failed', () {
      const Result<int> result = Failed(UnknownFailure());
      final captured = <int>[];

      result.onSuccess(captured.add);

      expect(captured, isEmpty);
    });

    test('onFailure runs the action and returns the same instance', () {
      const failure = AuthFailure(message: 'denied');
      const Result<int> result = Failed(failure);
      final captured = <Failure>[];

      final chained = result.onFailure(captured.add);

      expect(captured, [failure]);
      expect(identical(chained, result), isTrue);
    });

    test('onFailure is a no-op for a Success', () {
      const Result<int> result = Success(1);
      final captured = <Failure>[];

      result.onFailure(captured.add);

      expect(captured, isEmpty);
    });
  });

  group('Equality contract', () {
    test('Success values are equal by value', () {
      expect(const Success<int>(1), equals(const Success<int>(1)));
      expect(const Success<int>(1), isNot(equals(const Success<int>(2))));
    });

    test('Failed values are equal by failure', () {
      const a = Failed<int>(NetworkFailure(message: 'offline'));
      const b = Failed<int>(NetworkFailure(message: 'offline'));
      const c = Failed<int>(NetworkFailure(message: 'timeout'));

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });

    test('equality is symmetric across differing type arguments', () {
      const a = Success<int>(1);
      const b = Success<num>(1);

      expect(a == b, isFalse);
      expect(b == a, isFalse);
    });

    test('Success and Failed are never equal', () {
      const Result<int> success = Success(1);
      const Result<int> failed = Failed(UnknownFailure());

      expect(success, isNot(equals(failed)));
    });
  });

  group('guard', () {
    test('returns Success when the body completes normally', () async {
      final result = await Result.guard(() async => 42);

      expect(result, const Success<int>(42));
    });

    test('maps a thrown AppException through the exception mapper', () async {
      final result = await Result.guard<int>(
        () async => throw const AuthException(
          'bad credentials',
          code: 'wrong-password',
        ),
      );

      expect(result, isA<Failed<int>>());
      final failure = result.failureOrNull;
      expect(failure, isA<AuthFailure>());
      if (failure case AuthFailure(:final code)) {
        expect(code, 'wrong-password');
      } else {
        fail('expected AuthFailure');
      }
    });

    test('captures the stack trace at the catch site', () async {
      final result = await Result.guard<int>(
        () async => throw const StorageException('write failed'),
      );

      expect(result.failureOrNull?.stackTrace, isNotNull);
    });

    test('maps a non-AppException throw to UnknownFailure', () async {
      final result = await Result.guard<int>(
        () async => throw StateError('unexpected'),
      );

      expect(result.failureOrNull, isA<UnknownFailure>());
    });
  });

  group('guardSync', () {
    test('returns Success when the body completes normally', () {
      final result = Result.guardSync(() => 'done');

      expect(result, const Success<String>('done'));
    });

    test('maps a thrown AppException through the exception mapper', () {
      final result = Result.guardSync<String>(
        () => throw const NetworkException('offline'),
      );

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.failureOrNull?.message, 'offline');
    });
  });
}
