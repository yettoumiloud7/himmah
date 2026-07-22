/// Himmah's Hive box-name registry (Database Architecture §2.7).
///
/// Every per-user box is namespaced `u_{uid}_{name}` (Design Decision 5):
/// account switching on one device must never mix accounts or destroy
/// another account's unsynced sync queue. Only [settings] is global.
///
/// All box opens go through these members — never a string literal at the
/// call site. The storage-foundation task's box manager consumes this
/// registry; repositories receive opened boxes and never see names.
library;

/// Central registry of every Hive box name in Himmah.
abstract final class HiveBoxNames {
  /// Prefix for every per-user box.
  static const String _userPrefix = 'u_';

  // ---- global (pre-auth) ----

  /// Global app settings: locale, theme, onboarding flags.
  /// Holds nothing sensitive by policy (opened before authentication).
  static const String settings = 'settings';

  // ---- per-user: state (in-memory `Box` — dashboard-hot, bounded) ----

  /// User profile + preferences mirror.
  static String profile(String uid) => '$_userPrefix${uid}_profile';

  /// Goals (current state).
  static String goals(String uid) => '$_userPrefix${uid}_goals';

  /// Reusable goal templates (rev 1.2).
  static String goalTemplates(String uid) =>
      '$_userPrefix${uid}_goal_templates';

  /// Habits (current state).
  static String habits(String uid) => '$_userPrefix${uid}_habits';

  /// Precomputed daily KPI records (key = `yyyy-MM-dd`).
  static String kpiDaily(String uid) => '$_userPrefix${uid}_kpi_daily';

  /// Singleton state records: quran / gamification / streaks.
  static String state(String uid) => '$_userPrefix${uid}_state';

  /// Reminder configurations.
  static String reminders(String uid) => '$_userPrefix${uid}_reminders';

  /// Unlocked achievements.
  static String achievements(String uid) => '$_userPrefix${uid}_achievements';

  /// Partnership record mirror.
  static String partnership(String uid) => '$_userPrefix${uid}_partnership';

  /// Partner's goals shared with me (read-only mirror).
  static String sharedGoals(String uid) => '$_userPrefix${uid}_shared_goals';

  // ---- per-user: history (`LazyBox` — unbounded, memory-flat) ----

  /// Goal completion history.
  static String goalLogs(String uid) => '$_userPrefix${uid}_goal_logs';

  /// Goal comments (own + partner's).
  static String goalComments(String uid) =>
      '$_userPrefix${uid}_goal_comments';

  /// Habit completion history.
  static String habitLogs(String uid) => '$_userPrefix${uid}_habit_logs';

  /// Typed worship events.
  static String worshipLogs(String uid) => '$_userPrefix${uid}_worship_logs';

  /// Learning study sessions.
  static String studySessions(String uid) =>
      '$_userPrefix${uid}_study_sessions';

  /// Typed health events.
  static String healthLogs(String uid) => '$_userPrefix${uid}_health_logs';

  /// Daily journal entries (key = `yyyy-MM-dd`).
  static String journal(String uid) => '$_userPrefix${uid}_journal';

  /// Daily check-ins (key = `yyyy-MM-dd`; rev 1.1).
  static String dailyCheckIns(String uid) =>
      '$_userPrefix${uid}_daily_checkins';

  /// Freeform tags (rev 1.1).
  static String tags(String uid) => '$_userPrefix${uid}_tags';

  /// User-defined categories (rev 1.1; feature V1.5).
  static String categories(String uid) =>
      '$_userPrefix${uid}_categories';

  /// Attachment metadata (rev 1.1; future feature).
  static String attachments(String uid) =>
      '$_userPrefix${uid}_attachments';

  /// AI insights (rev 1.1; future feature).
  static String aiInsights(String uid) =>
      '$_userPrefix${uid}_ai_insights';

  /// Local-only in-app notification center (not synced by design).
  static String notifications(String uid) =>
      '$_userPrefix${uid}_notifications';

  /// Reserved: archived goals overflow (Database Architecture §6,
  /// Performance risk). Not opened until the archival migration activates.
  static String goalArchive(String uid) => '$_userPrefix${uid}_goal_archive';

  // ---- per-user: sync infrastructure ----

  /// The persisted offline delta queue (Database Architecture §2.9.2;
  /// System Architecture Decision 5).
  static String syncQueue(String uid) => '$_userPrefix${uid}_sync_queue';

  /// Per-collection pull checkpoints + local schema versions.
  static String syncState(String uid) => '$_userPrefix${uid}_sync_state';
}
