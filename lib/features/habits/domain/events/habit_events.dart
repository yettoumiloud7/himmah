import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/completion_status.dart';
import 'package:himmah/core/domain/domain_event.dart';
import 'package:himmah/core/utils/local_date.dart';

part 'habit_events.freezed.dart';

/// Raised when a habit receives a completion log (reserved shape; the
/// dispatcher is deferred — see `core/domain/domain_event.dart`).
/// Future consumers: streaks, quota tracking, XP.
@freezed
abstract class HabitCheckedEvent
    with _$HabitCheckedEvent
    implements DomainEvent {
  const factory HabitCheckedEvent({
    /// Unique identity of this occurrence (UUIDv7, supplied by the use case).
    required String eventId,

    /// When it happened (UTC).
    required DateTime occurredAt,

    /// The checked habit.
    required String habitId,

    /// The local day the check belongs to.
    required LocalDate localDate,

    /// The recorded outcome.
    required CompletionStatus status,
  }) = _HabitCheckedEvent;

  const HabitCheckedEvent._();

  @override
  String get aggregateId => habitId;
}
