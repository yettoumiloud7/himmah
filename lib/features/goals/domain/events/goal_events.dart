import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/domain_event.dart';
import 'package:himmah/core/utils/local_date.dart';

part 'goal_events.freezed.dart';

/// Raised when a goal receives a completion log (reserved shape; the
/// dispatcher is deferred — see `core/domain/domain_event.dart`).
/// Future consumers: KPI recalculation, streak advancement, partner
/// notification (System Architecture §2.9).
@freezed
abstract class GoalCompletedEvent
    with _$GoalCompletedEvent
    implements DomainEvent {
  const factory GoalCompletedEvent({
    /// Unique identity of this occurrence (UUIDv7, supplied by the use case).
    required String eventId,

    /// When it happened (UTC).
    required DateTime occurredAt,

    /// The completed goal.
    required String goalId,

    /// The local day the completion belongs to.
    required LocalDate localDate,

    /// The recorded outcome (completed/partial — skips raise nothing).
    required CompletionStatus status,
  }) = _GoalCompletedEvent;

  const GoalCompletedEvent._();

  @override
  String get aggregateId => goalId;
}
