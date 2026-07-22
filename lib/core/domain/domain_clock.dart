import 'package:himmah/core/utils/local_date.dart';

/// The domain's time port — **domain logic never calls `DateTime.now()`
/// directly** (Founder architectural rule; testability + future
/// scheduling features).
///
/// Injected via Riverpod (ADR-009) into use cases and any domain service
/// that needs "now". Entities remain clock-free: they *receive* instants
/// and dates as parameters (see `SyncMeta.create(now)`, `Streak.record`),
/// which is why this port lives beside them rather than inside them.
///
/// `LocalDate.today()` predates this port and is retained for
/// backward-compatible presentation convenience — its documentation now
/// directs domain logic here.
abstract interface class DomainClock {
  /// The current instant in UTC.
  DateTime nowUtc();

  /// Today as a local calendar day (Database Architecture D6 semantics).
  LocalDate today();
}

/// Production [DomainClock] backed by the system clock.
final class SystemDomainClock implements DomainClock {
  /// Creates the system clock. Stateless; safe to share.
  const SystemDomainClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();

  @override
  LocalDate today() => LocalDate.fromDateTime(DateTime.now());
}
