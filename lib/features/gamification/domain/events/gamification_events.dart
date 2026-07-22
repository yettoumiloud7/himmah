import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/domain_event.dart';

part 'gamification_events.freezed.dart';

/// Raised when a badge is unlocked (reserved shape; dispatcher deferred —
/// see `core/domain/domain_event.dart`). Future consumers: celebration
/// UI, in-app notifications, partner notifications.
@freezed
abstract class BadgeUnlockedEvent
    with _$BadgeUnlockedEvent
    implements DomainEvent {
  const factory BadgeUnlockedEvent({
    /// Unique identity of this occurrence (UUIDv7, supplied by the use case).
    required String eventId,

    /// When it happened (UTC).
    required DateTime occurredAt,

    /// The unlocked badge's stable code.
    required String badgeCode,
  }) = _BadgeUnlockedEvent;

  const BadgeUnlockedEvent._();

  @override
  String get aggregateId => badgeCode;
}
