import 'package:flutter_test/flutter_test.dart';
import 'package:himmah/core/utils/id_generator.dart';

void main() {
  const generator = UuidV7IdGenerator();

  final uuidPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );

  group('UuidV7IdGenerator', () {
    test('produces canonical lowercase UUIDs', () {
      expect(generator.newId(), matches(uuidPattern));
    });

    test('produces version 7 identifiers', () {
      // The version nibble is the first character of the third group.
      expect(generator.newId()[14], '7');
    });

    test('never collides across many generations', () {
      final ids = {for (var i = 0; i < 1000; i++) generator.newId()};

      expect(ids, hasLength(1000));
    });

    test('is time-ordered across a real clock tick '
        '(Database Architecture §2.2)', () async {
      final earlier = generator.newId();
      await Future<void>.delayed(const Duration(milliseconds: 5));
      final later = generator.newId();

      expect(earlier.compareTo(later), isNegative);
    });
  });
}
