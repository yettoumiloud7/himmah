/// Himmah's Firestore path registry (Database Architecture §2.4).
///
/// Every Firestore access goes through these builders — never a string
/// literal at the call site. Collection *names* (segments) and *paths*
/// (slash-joined) are both exposed: remote data sources compose references
/// from paths; collection-group queries and security-rules tooling need the
/// bare segment names.
library;

/// Central registry of Himmah's Firestore collections and documents.
abstract final class FirestorePaths {
  // ---- root collection segments ----

  /// Root collection of per-user subtrees.
  static const String usersCollection = 'users';

  /// Root collection of partnerships (shared by two users).
  static const String partnershipsCollection = 'partnerships';

  /// Reserved: global read-only content library (verses/hadith).
  static const String contentCollection = 'content';

  // ---- per-user subcollection segments ----
  // Also used as collection-group ids and in `firestore.indexes.json`.

  /// Goals subcollection segment (all categories, including learning).
  static const String goalsCollection = 'goals';

  /// Reusable goal templates segment (rev 1.2).
  static const String goalTemplatesCollection = 'goal_templates';

  /// Comments subcollection segment (under a goal document).
  static const String commentsCollection = 'comments';

  /// Goal completion events segment.
  static const String goalLogsCollection = 'goal_logs';

  /// Habits segment.
  static const String habitsCollection = 'habits';

  /// Habit completion events segment.
  static const String habitLogsCollection = 'habit_logs';

  /// Typed worship events segment.
  static const String worshipLogsCollection = 'worship_logs';

  /// Learning study sessions segment.
  static const String studySessionsCollection = 'study_sessions';

  /// Typed health events segment.
  static const String healthLogsCollection = 'health_logs';

  /// Daily journal entries segment (doc id = `yyyy-MM-dd`).
  static const String journalEntriesCollection = 'journal_entries';

  /// Daily check-ins segment (doc id = `yyyy-MM-dd`; rev 1.1).
  static const String dailyCheckInsCollection = 'daily_checkins';

  /// Freeform tags segment (rev 1.1).
  static const String tagsCollection = 'tags';

  /// User-defined categories segment (rev 1.1; feature V1.5).
  static const String categoriesCollection = 'categories';

  /// Attachments metadata segment (rev 1.1; future feature).
  static const String attachmentsCollection = 'attachments';

  /// AI insights segment (rev 1.1; future feature).
  static const String aiInsightsCollection = 'ai_insights';

  /// Precomputed daily KPI segment (doc id = `yyyy-MM-dd`).
  static const String kpiDailyCollection = 'kpi_daily';

  /// Singleton state documents segment (quran/gamification/streaks).
  static const String stateCollection = 'state';

  /// Reminder configurations segment.
  static const String remindersCollection = 'reminders';

  /// Unlocked achievements segment.
  static const String achievementsCollection = 'achievements';

  /// Device registrations segment (FCM tokens; Milestone 8).
  static const String devicesCollection = 'devices';

  /// Reserved: report cache segment (Milestone 6).
  static const String reportsCollection = 'reports';

  // ---- singleton state document ids (within `state/`) ----

  /// Quran memorization/review state document id.
  static const String quranStateDoc = 'quran';

  /// XP / level / streak-aggregate state document id.
  static const String gamificationStateDoc = 'gamification';

  // ---- path builders ----

  /// `users/{uid}`
  static String userDoc(String uid) => '$usersCollection/$uid';

  /// `users/{uid}/goals`
  static String goals(String uid) => '${userDoc(uid)}/$goalsCollection';

  /// `users/{uid}/goals/{goalId}`
  static String goalDoc(String uid, String goalId) =>
      '${goals(uid)}/$goalId';

  /// `users/{uid}/goals/{goalId}/comments`
  static String goalComments(String uid, String goalId) =>
      '${goalDoc(uid, goalId)}/$commentsCollection';

  /// `users/{uid}/goal_logs`
  static String goalLogs(String uid) =>
      '${userDoc(uid)}/$goalLogsCollection';

  /// `users/{uid}/goal_templates`
  static String goalTemplates(String uid) =>
      '${userDoc(uid)}/$goalTemplatesCollection';

  /// `users/{uid}/habits`
  static String habits(String uid) => '${userDoc(uid)}/$habitsCollection';

  /// `users/{uid}/habit_logs`
  static String habitLogs(String uid) =>
      '${userDoc(uid)}/$habitLogsCollection';

  /// `users/{uid}/worship_logs`
  static String worshipLogs(String uid) =>
      '${userDoc(uid)}/$worshipLogsCollection';

  /// `users/{uid}/study_sessions`
  static String studySessions(String uid) =>
      '${userDoc(uid)}/$studySessionsCollection';

  /// `users/{uid}/health_logs`
  static String healthLogs(String uid) =>
      '${userDoc(uid)}/$healthLogsCollection';

  /// `users/{uid}/journal_entries`
  static String journalEntries(String uid) =>
      '${userDoc(uid)}/$journalEntriesCollection';

  /// `users/{uid}/daily_checkins`
  static String dailyCheckIns(String uid) =>
      '${userDoc(uid)}/$dailyCheckInsCollection';

  /// `users/{uid}/tags`
  static String tags(String uid) => '${userDoc(uid)}/$tagsCollection';

  /// `users/{uid}/categories`
  static String categories(String uid) =>
      '${userDoc(uid)}/$categoriesCollection';

  /// `users/{uid}/attachments`
  static String attachments(String uid) =>
      '${userDoc(uid)}/$attachmentsCollection';

  /// `users/{uid}/ai_insights`
  static String aiInsights(String uid) =>
      '${userDoc(uid)}/$aiInsightsCollection';

  /// `users/{uid}/kpi_daily`
  static String kpiDaily(String uid) =>
      '${userDoc(uid)}/$kpiDailyCollection';

  /// `users/{uid}/state`
  static String state(String uid) => '${userDoc(uid)}/$stateCollection';

  /// `users/{uid}/state/quran`
  static String quranState(String uid) =>
      '${state(uid)}/$quranStateDoc';

  /// `users/{uid}/state/gamification`
  static String gamificationState(String uid) =>
      '${state(uid)}/$gamificationStateDoc';

  /// `users/{uid}/reminders`
  static String reminders(String uid) =>
      '${userDoc(uid)}/$remindersCollection';

  /// `users/{uid}/achievements`
  static String achievements(String uid) =>
      '${userDoc(uid)}/$achievementsCollection';

  /// `users/{uid}/devices`
  static String devices(String uid) =>
      '${userDoc(uid)}/$devicesCollection';

  /// `partnerships/{pairId}`
  static String partnershipDoc(String pairId) =>
      '$partnershipsCollection/$pairId';

  /// Deterministic partnership document id: the two member uids, sorted
  /// and joined — duplicate-proof by construction (Database Architecture
  /// §2.2). Throws [ArgumentError] if the uids are equal.
  static String partnershipId(String uidA, String uidB) {
    if (uidA == uidB) {
      throw ArgumentError.value(
        uidB,
        'uidB',
        'a partnership requires two distinct users',
      );
    }
    final sorted = [uidA, uidB]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }
}
