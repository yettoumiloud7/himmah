import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/domain_event.dart';
import 'package:himmah/features/notifications/domain/entities/reminder.dart';

part 'notification_events.freezed.dart';

/// Raised when a reminder fires (reserved shape; dispatcher deferred —
/// see `core/domain/domain_event.dart`). Future consumers: notification
/// center entries, smart-timing analytics.
@freezed
abstract class ReminderTriggeredEvent
    with _$ReminderTriggeredEvent
    implements DomainEvent {
  const factory ReminderTriggeredEvent({
    /// Unique identity of this occurrence (UUIDv7, supplied by the use case).
    required String eventId,

    /// When it happened (UTC).
    required DateTime occurredAt,

    /// The reminder that fired.
    required String reminderId,

    /// What kind of reminder it was.
    required ReminderType type,
  }) = _ReminderTriggeredEvent;

  const ReminderTriggeredEvent._();

  @override
  String get aggregateId => reminderId;
}
