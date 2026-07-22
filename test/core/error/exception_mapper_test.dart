import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/error/exception_mapper.dart';
import 'package:himmah/core/error/exceptions.dart';
import 'package:himmah/core/error/failures.dart';

void main() {
  group('AppException → Failure mapping', () {
    test('NetworkException → NetworkFailure, message preserved', () {
      const exception = NetworkException('no route to host');

      final failure = mapExceptionToFailure(exception);

      expect(failure, isA<NetworkFailure>());
      expect(failure.message, 'no route to host');
    });

    test('ServerException → ServerFailure, code propagated', () {
      const exception = ServerException('rejected', code: 'unavailable');

      final failure = mapExceptionToFailure(exception);

      expect(failure, isA<ServerFailure>());
      if (failure case ServerFailure(:final code)) {
        expect(code, 'unavailable');
      } else {
        fail('expected ServerFailure');
      }
    });

    test('AuthException → AuthFailure, code propagated', () {
      const exception = AuthException('denied', code: 'wrong-password');

      final failure = mapExceptionToFailure(exception);

      expect(failure, isA<AuthFailure>());
      if (failure case AuthFailure(:final code)) {
        expect(code, 'wrong-password');
      } else {
        fail('expected AuthFailure');
      }
    });

    test('StorageException → StorageFailure', () {
      const exception = StorageException('box corrupt');

      expect(mapExceptionToFailure(exception), isA<StorageFailure>());
    });

    test('ValidationException → ValidationFailure, fieldErrors propagated',
        () {
      const exception = ValidationException(
        'invalid input',
        fieldErrors: {'email': 'invalid format'},
      );

      final failure = mapExceptionToFailure(exception);

      expect(failure, isA<ValidationFailure>());
      if (failure case ValidationFailure(:final fieldErrors)) {
        expect(fieldErrors, {'email': 'invalid format'});
      } else {
        fail('expected ValidationFailure');
      }
    });

    test(
        'SyncConflictException → SyncConflictFailure, '
        'entity identifiers propagated', () {
      const exception = SyncConflictException(
        'visibility conflict',
        entityType: 'goal',
        entityId: 'g-42',
      );

      final failure = mapExceptionToFailure(exception);

      expect(failure, isA<SyncConflictFailure>());
      if (failure case SyncConflictFailure(:final entityType, :final entityId)) {
        expect(entityType, 'goal');
        expect(entityId, 'g-42');
      } else {
        fail('expected SyncConflictFailure');
      }
    });

    test('PermissionException → PermissionFailure, permission propagated',
        () {
      const exception = PermissionException(
        'denied by user',
        permission: 'notifications',
      );

      final failure = mapExceptionToFailure(exception);

      expect(failure, isA<PermissionFailure>());
      if (failure case PermissionFailure(:final permission)) {
        expect(permission, 'notifications');
      } else {
        fail('expected PermissionFailure');
      }
    });
  });

  group('Diagnostics propagation', () {
    test('the exception itself becomes cause when it has no inner cause', () {
      const exception = NetworkException('offline');

      final failure = mapExceptionToFailure(exception);

      expect(failure.cause, same(exception));
    });

    test('an inner cause takes precedence over the exception itself', () {
      const inner = FormatException('bad json');
      const exception = ServerException('parse failed', cause: inner);

      final failure = mapExceptionToFailure(exception);

      expect(failure.cause, same(inner));
    });

    test('the catch-site stack trace takes precedence over the trace '
        'carried by the exception', () {
      final ownTrace = StackTrace.current;
      final catchTrace = StackTrace.current;
      final exception = NetworkException('offline', stackTrace: ownTrace);

      final failure = mapExceptionToFailure(exception, catchTrace);

      expect(failure.stackTrace, same(catchTrace));
    });

    test('falls back to the trace carried by the exception when the '
        'catch site supplies none', () {
      final ownTrace = StackTrace.current;
      final exception = NetworkException('offline', stackTrace: ownTrace);

      final failure = mapExceptionToFailure(exception);

      expect(failure.stackTrace, same(ownTrace));
    });
  });

  group('Unknown fallback', () {
    test('a non-AppException maps to UnknownFailure with the original '
        'preserved as cause', () {
      final error = StateError('unexpected');

      final failure = mapExceptionToFailure(error);

      expect(failure, isA<UnknownFailure>());
      expect(failure.cause, same(error));
      expect(failure.message, contains('unexpected'));
    });
  });

  group('AppException diagnostics', () {
    test('toString names the concrete type and message', () {
      const exception = AuthException('denied');

      expect(exception.toString(), 'AuthException: denied');
    });
  });
}
