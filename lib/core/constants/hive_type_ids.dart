/// Himmah's **permanent** Hive typeId registry.
///
/// Hive typeIds are written into every record on disk. They must be unique
/// and **must never change or be reused** once an adapter has shipped —
/// renumbering corrupts existing installs (Database Architecture §2.7).
///
/// ## The law of this file
/// 1. Every `TypeAdapter` in the codebase takes its typeId from a constant
///    here — never a literal at the adapter site.
/// 2. New ids are allocated from the owning feature's reserved range below.
/// 3. A deprecated adapter's id is marked `// RETIRED — do not reuse` and
///    kept in [all] forever.
/// 4. [all] must list every allocated id; `hive_type_ids_test.dart` enforces
///    uniqueness and range membership on every CI run.
///
/// ## V1 serialization note (Task 7)
/// Aggregate DTO adapters serialize nested value objects and enums as
/// maps/strings via the shared codecs — so several allocated ids below
/// (recurrence, milestone, goalDependency, goalMetric, measurementType,
/// goalMetricStrategy, enum ids) are **reserved, not yet bound to an
/// adapter**. Allocation is permanent either way; binding one later is
/// additive.
///
/// ## Reserved ranges (0–223 usable; 224+ reserved by Hive)
/// | Range    | Owner                    |
/// |----------|--------------------------|
/// | 0–9      | core / sync              |
/// | 10–19    | user / profile           |
/// | 20–34    | goals                    |
/// | 35–44    | habits                   |
/// | 45–59    | worship                  |
/// | 60–69    | learning                 |
/// | 70–79    | health                   |
/// | 80–89    | journal                  |
/// | 90–99    | kpi                      |
/// | 100–109  | gamification             |
/// | 110–119  | notifications            |
/// | 120–129  | partnership / sharing    |
/// | 130–139  | cross-feature shared     |
/// | 140–149  | goals (extension)        |
/// | 150–223  | unallocated              |
library;

/// Central allocation of every Hive typeId in Himmah.
abstract final class HiveTypeIds {
  // ---- core / sync (0–9) ----

  /// A queued offline write (Database Architecture §2.9.2).
  static const int syncOperation = 0;

  /// Enum: create / update / delete.
  static const int syncOpType = 1;

  /// Enum: pending / inFlight / error.
  static const int syncOpStatus = 2;

  // ---- user / profile (10–19) ----

  /// The signed-in user's profile + preferences record.
  static const int userProfile = 10;

  /// App-level settings record (locale, theme, flags).
  static const int appSettings = 11;

  // ---- goals (20–34) ----

  /// A goal (all categories, including learning).
  static const int goal = 20;

  /// Enum: worship / learning / health / career / relationships /
  /// personalGrowth / productivity.
  static const int goalCategory = 21;

  /// Enum: high / medium / low.
  static const int goalPriority = 22;

  /// Enum: active / archived lifecycle — shared by goals and habits.
  static const int lifecycle = 23;

  /// Recurrence rule value object.
  static const int recurrence = 24;

  /// A goal completion event (Database Architecture §2.4 `goal_logs`).
  static const int goalLog = 25;

  /// Enum: completed / partial / skipped — shared by goal and habit logs.
  static const int completionStatus = 26;

  /// A comment on a goal (own or partner's).
  static const int goalComment = 27;

  /// Enum: private / shared scope (core/domain; high-stakes field).
  /// Historically allocated in the goals range — the value is permanent.
  static const int shareScope = 28;

  /// Embedded milestone value object on a goal.
  static const int milestone = 29;

  /// A user-defined category (maps onto a [goalCategory] KPI dimension).
  static const int category = 30;

  /// Embedded goal-dependency value object.
  static const int goalDependency = 31;

  /// A reusable goal template (blueprint aggregate).
  static const int goalTemplate = 32;

  /// Embedded measurable-progress value object on a goal.
  static const int goalMetric = 33;

  /// Enum: the twelve measurement kinds.
  static const int measurementType = 34;
  // NOTE: the goals range (20–34) is now exactly full — the next
  // goals-owned allocation opens a new range from the unallocated pool.

  // ---- habits (35–44) ----

  /// A habit definition.
  static const int habit = 35;

  /// A habit completion event.
  static const int habitLog = 36;

  /// Enum: daily / weekly / monthly.
  static const int habitFrequency = 37;

  // ---- worship (45–59) ----

  /// A typed worship event (prayer/adhkar/quran/fasting/charity).
  static const int worshipLog = 45;

  /// Enum: the worship log discriminator.
  static const int worshipType = 46;

  /// Enum: fajr / dhuhr / asr / maghrib / isha.
  static const int prayerName = 47;

  /// Quran memorization/review state singleton.
  static const int quranState = 48;

  /// Enum: morning / evening / postPrayer / sleep adhkar slot.
  static const int adhkarSlot = 49;

  /// Enum: monday / thursday / whiteDays / ramadan / voluntary.
  static const int fastingType = 50;

  // ---- learning (60–69) ----

  /// A study session attached to a learning goal.
  static const int studySession = 60;

  // ---- health (70–79) ----

  /// A typed health event (water/exercise/sleep/weight).
  static const int healthLog = 70;

  /// Enum: the health log discriminator.
  static const int healthMetricType = 71;

  // ---- journal (80–89) ----

  /// A daily journal entry (key = local date).
  static const int journalEntry = 80;

  /// Enum: mood scale shared by journal entries and daily check-ins.
  static const int mood = 81;

  /// A lightweight daily check-in record (key = local date).
  static const int dailyCheckIn = 82;

  // ---- kpi (90–99) ----

  /// A precomputed daily KPI record (key = local date).
  static const int kpiDaily = 90;

  // ---- gamification (100–109) ----

  /// An unlocked achievement record (key = badge code).
  static const int achievement = 100;

  /// XP / level / streak-aggregate state singleton.
  static const int gamificationState = 101;

  /// A badge definition (catalog item).
  static const int badge = 102;

  /// A streak state record (key = subject).
  static const int streak = 103;

  // ---- notifications (110–119) ----

  /// A reminder configuration.
  static const int reminder = 110;

  /// Enum: reminder kind (prayer/goal/habit/quran/health/custom).
  static const int reminderType = 111;

  /// A local-only in-app notification record.
  static const int appNotification = 112;

  /// Enum: in-app notification kind.
  static const int notificationKind = 113;

  // ---- partnership / sharing (120–129) ----

  /// The partnership record (mirror of `partnerships/{pairId}`).
  static const int partnership = 120;

  /// Enum: pending / active / dissolved.
  static const int partnershipStatus = 121;

  // ---- cross-feature shared domain (130–139) ----

  /// A freeform tag (core/domain).
  static const int tag = 130;

  /// An attachment record (core/domain; future feature).
  static const int attachment = 131;

  /// Enum: attachment upload status.
  static const int attachmentStatus = 132;

  /// Enum: attachment owner kind.
  static const int attachmentOwnerType = 133;

  /// An AI-generated insight (core/domain; future feature).
  static const int aiInsight = 134;

  /// Enum: easy / moderate / hard (core/domain).
  static const int difficulty = 135;

  /// Enum: low / medium / high demanded energy (core/domain).
  static const int energyLevel = 136;

  // ---- goals extension (140–149) ----

  /// The metric aggregation strategy value object (sealed union).
  static const int goalMetricStrategy = 140;

  /// Every allocated id. Append when allocating; never remove.
  /// Enforced unique + in-range by `hive_type_ids_test.dart`.
  static const List<int> all = [
    syncOperation, syncOpType, syncOpStatus,
    userProfile, appSettings,
    goal, goalCategory, goalPriority, lifecycle, recurrence,
    goalLog, completionStatus, goalComment, shareScope, milestone, category,
    goalDependency, goalTemplate, goalMetric, measurementType,
    habit, habitLog, habitFrequency,
    worshipLog, worshipType, prayerName, quranState, adhkarSlot, fastingType,
    studySession,
    healthLog, healthMetricType,
    journalEntry, mood, dailyCheckIn,
    kpiDaily,
    achievement, gamificationState, badge, streak,
    reminder, reminderType, appNotification, notificationKind,
    partnership, partnershipStatus,
    tag, attachment, attachmentStatus, attachmentOwnerType, aiInsight,
    difficulty, energyLevel,
    goalMetricStrategy,
  ];
}
