import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';
import 'package:himmah/core/utils/local_date.dart';
import 'package:himmah/features/journal/domain/entities/mood.dart';

part 'journal_entry.freezed.dart';

/// The daily journal entry (PRD FR-8; Database Architecture §2.4
/// `journal_entries`; Hive typeId: `HiveTypeIds.journalEntry`).
///
/// **Natural-key aggregate:** identity is [localDate] — one entry per local
/// calendar day by construction (Database Architecture D4); the storage key
/// / document id is `localDate.isoString`. Multiple thoughts in a day live
/// inside the entry's sections, not as extra entries.
@freezed
abstract class JournalEntry with _$JournalEntry {
  const factory JournalEntry({
    /// Sync envelope.
    required SyncMeta meta,

    /// Identity: the local calendar day this entry belongs to.
    required LocalDate localDate,

    /// Optional mood indicator.
    Mood? mood,

    /// Free reflection on the day (PRD: guided or free).
    @Default('') String reflection,

    /// Things the user is grateful for (PRD: "3 things"; not enforced —
    /// gratitude is invited, never demanded).
    @Default(<String>[]) List<String> gratitude,

    /// Lessons learned.
    @Default('') String lessons,

    /// Challenges faced.
    @Default('') String challenges,

    /// Freeform personal notes.
    @Default('') String notes,

    /// Reserved: `Attachment` ids (photos/files) — the entity ships in a
    /// future milestone; the reference list exists now so adding it never
    /// changes this shape (PRD FR-8.2).
    @Default(<String>[]) List<String> attachmentIds,
  }) = _JournalEntry;

  const JournalEntry._();

  /// Whether the user actually wrote anything (drives empty-state UX and
  /// keeps blank auto-created entries out of streak/KPI counting).
  bool get hasContent =>
      mood != null ||
      reflection.trim().isNotEmpty ||
      gratitude.isNotEmpty ||
      lessons.trim().isNotEmpty ||
      challenges.trim().isNotEmpty ||
      notes.trim().isNotEmpty;
}
