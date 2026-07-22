import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/error/failures.dart';

void main() {
  group('Failure equality', () {
    test('same type with the same message are equal (value semantics)', () {
      const a = NetworkFailure(message: 'offline');
      const b = NetworkFailure(message: 'offline');

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('different types are never equal, even with identical messages', () {
      const network = NetworkFailure(message: 'boom');
      const storage = StorageFailure(message: 'boom');

      expect(network, isNot(equals(storage)));
    });

    test('cause is diagnostic only — excluded from equality', () {
      final withCause = NetworkFailure(
        message: 'offline',
        cause: Exception('socket closed'),
      );
      const bare = NetworkFailure(message: 'offline');

      expect(withCause, equals(bare));
    });

    test('stackTrace is diagnostic only — excluded from equality', () {
      final withTrace = StorageFailure(
        message: 'box corrupt',
        stackTrace: StackTrace.current,
      );
      const bare = StorageFailure(message: 'box corrupt');

      expect(withTrace, equals(bare));
    });
  });

  group('Type-specific identity fields', () {
    test('ServerFailure.code participates in equality', () {
      const a = ServerFailure(message: 'error', code: 'unavailable');
      const b = ServerFailure(message: 'error', code: 'unavailable');
      const c = ServerFailure(message: 'error', code: 'aborted');

      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });

    test('AuthFailure.code participates in equality', () {
      const a = AuthFailure(message: 'denied', code: 'wrong-password');
      const b = AuthFailure(message: 'denied', code: 'user-disabled');

      expect(a, isNot(equals(b)));
    });

    test('ValidationFailure.fieldErrors uses deep map equality', () {
      const a = ValidationFailure(fieldErrors: {'email': 'invalid'});
      const b = ValidationFailure(fieldErrors: {'email': 'invalid'});
      const c = ValidationFailure(fieldErrors: {'email': 'required'});

      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });

    test('SyncConflictFailure entity identifiers participate in equality',
        () {
      const a = SyncConflictFailure(entityType: 'goal', entityId: 'g-1');
      const b = SyncConflictFailure(entityType: 'goal', entityId: 'g-1');
      const c = SyncConflictFailure(entityType: 'goal', entityId: 'g-2');

      expect(a, equals(b));
      expect(a, isNot(equals(c)));
    });

    test('PermissionFailure.permission participates in equality', () {
      const a = PermissionFailure(permission: 'notifications');
      const b = PermissionFailure(permission: 'location');

      expect(a, isNot(equals(b)));
    });
  });

  group('Ergonomics', () {
    test('every failure type is constructible with a sensible default', () {
      const failures = <Failure>[
        NetworkFailure(),
        ServerFailure(),
        AuthFailure(),
        ValidationFailure(),
        StorageFailure(),
        SyncConflictFailure(),
        PermissionFailure(),
        UnknownFailure(),
      ];

      for (final failure in failures) {
        expect(failure.message, isNotEmpty);
      }
    });

    test('toString includes the concrete type and message (stringify)', () {
      const failure = NetworkFailure(message: 'offline');

      expect(failure.toString(), contains('NetworkFailure'));
      expect(failure.toString(), contains('offline'));
    });
  });
}
