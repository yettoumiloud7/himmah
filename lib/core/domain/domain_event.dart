/// The domain-event contract — **reserved seam, bus deliberately deferred**.
///
/// Concrete events (past-tense, `*Event` suffix) live in their owning
/// features (`goals/domain/events/`, `habits/domain/events/`, …) and
/// implement this contract, so their shapes are stable from day one.
///
/// ## What is deliberately NOT built yet
/// - No event bus / dispatcher: cross-feature reactions are currently
///   direct use-case orchestration. **Trigger to build it:** when the KPI
///   engine (M5) or gamification (M6) would otherwise need base features
///   to import consumer features — the DAG violation the bus exists to
///   prevent (System Architecture §2.4).
/// - No persistence/outbox, no Hive typeIds: events are in-memory value
///   objects. An event log for sync/AI is a future, additive decision.
///
/// Wiring a dispatcher later therefore touches zero entity code — use
/// cases simply start handing the events they already construct to it.
library;

/// Something that happened in the domain, stated in the past tense.
///
/// Implementations are immutable (Freezed) value objects. [eventId] is a
/// UUIDv7 supplied by the raising use case (id generation never happens
/// inside entities); [occurredAt] is UTC.
abstract class DomainEvent {
  /// Const-enabling base constructor.
  const DomainEvent();

  /// Unique identity of this occurrence (UUIDv7).
  String get eventId;

  /// When it happened (UTC).
  DateTime get occurredAt;

  /// Identity of the aggregate this event is about.
  String get aggregateId;
}
