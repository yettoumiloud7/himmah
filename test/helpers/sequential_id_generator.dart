import 'package:himmah/core/utils/id_generator.dart';

/// Deterministic [IdGenerator] for tests (`id-1`, `id-2`, …).
final class SequentialIdGenerator implements IdGenerator {
  int _next = 0;

  @override
  String newId() => 'id-${++_next}';
}
