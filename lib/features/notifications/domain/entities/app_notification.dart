import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_notification.freezed.dart';

/// Kind of an in-app notification (PRD FR-12.2; Hive typeId:
/// `HiveTypeIds.notificationKind`).
enum NotificationKind {
  /// Achievement/badge unlocked.
  achievement,

  /// A reminder fired.
  reminder,

  /// Partner activity (shared goal completed, comment received).
  partner,

  /// A report is ready.
  report,

  /// Streak milestone or at-risk notice.
  streak,

  /// System/app messages.
  system,
}

/// A record in the in-app notification center (PRD FR-12.2: 30-day
/// history). Hive typeId: `HiveTypeIds.appNotification`.
///
/// **Deliberately local-only — no `SyncMeta`.** Notification history is a
/// per-device artifact: each device receives and renders its own stream,
/// and syncing read-states across devices adds cost without user value
/// (the *underlying* events — comments, achievements — already sync).
/// This is the documented exception to the envelope convention.
/// Named `AppNotification` to avoid Flutter's `Notification` class.
@freezed
abstract class AppNotification with _$AppNotification {
  @Assert('title.trim().isNotEmpty', 'a notification needs a title')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory AppNotification({
    /// UUIDv7 identity.
    required String id,

    /// When it was raised (UTC). Retention pruning (30 days) keys on this.
    required DateTime createdAt,

    /// What kind of event this is.
    required NotificationKind kind,

    /// Headline.
    required String title,

    /// Body text.
    @Default('') String body,

    /// Optional deep-link route resolved by GoRouter on tap
    /// (System Architecture §2.8).
    String? deepLink,

    /// When the user read it; `null` while unread.
    DateTime? readAt,
  }) = _AppNotification;

  const AppNotification._();

  /// Whether it is still unread.
  bool get isUnread => readAt == null;
}
