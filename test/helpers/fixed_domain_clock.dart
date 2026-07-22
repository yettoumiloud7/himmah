import 'package:himmah/core/domain/domain_clock.dart';
import 'package:himmah/core/utils/local_date.dart';

/// A deterministic [DomainClock] for tests — pins "now" to a chosen
/// instant so time-sensitive logic is reproducible.
final class FixedDomainClock implements DomainClock {
  /// Creates a clock frozen at [instant] (converted to UTC).
  FixedDomainClock(DateTime instant) : _instant = instant.toUtc();

  final DateTime _instant;

  @override
  DateTime nowUtc() => _instant;

  @override
  LocalDate today() => LocalDate.fromDateTime(_instant.toLocal());
}
