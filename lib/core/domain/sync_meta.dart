import 'package:freezed_annotation/freezed_annotation.dart';

part 'sync_meta.freezed.dart';

/// The domain-relevant subset of the sync envelope
/// (Database Architecture §2.3) carried by every syncable entity.
///
/// Purely infrastructural envelope fields — schema version `v` and the
/// last-writer device id `by` — are data-layer concerns and deliberately
/// absent here (ADR-006: the domain does not know serialization exists).
///
/// All instants are UTC by contract; [create] and [touch] enforce it.
@freezed
abstract class SyncMeta with _$SyncMeta {
  const factory SyncMeta({
    /// Instant of creation (client clock, UTC). Display/ordering only.
    required DateTime createdAt,

    /// Instant of the latest **local** edit (client clock, UTC). Drives
    /// local UI ordering before first sync.
    required DateTime updatedAt,

    /// The authoritative server timestamp of the last acknowledged push —
    /// `null` until the entity has synced at least once. Maintained by the
    /// sync engine; conflict resolution uses this, never client clocks
    /// (System Architecture §2.7).
    DateTime? serverUpdatedAt,

    /// Soft-delete tombstone instant (Database Architecture §2.9.5) —
    /// `null` while the entity is alive. Carrying the *when* (not just a
    /// flag) is what tombstone reclamation is scheduled against.
    DateTime? deletedAt,

    /// Record schema version (Database Architecture §2.3 `v`, §2.10),
    /// surfaced read-only to the domain for migration awareness; the data
    /// layer maintains it on write.
    @Default(1) int version,
  }) = _SyncMeta;

  const SyncMeta._();

  /// Fresh metadata for a newly created entity at [now].
  factory SyncMeta.create(DateTime now) {
    final utc = now.toUtc();
    return SyncMeta(createdAt: utc, updatedAt: utc);
  }

  /// Whether this entity is soft-deleted.
  bool get isDeleted => deletedAt != null;

  /// This metadata with [updatedAt] advanced to [now] — call on every edit.
  SyncMeta touch(DateTime now) => copyWith(updatedAt: now.toUtc());

  /// This metadata marked as a soft-delete tombstone at [now].
  SyncMeta tombstone(DateTime now) {
    final utc = now.toUtc();
    return copyWith(deletedAt: utc, updatedAt: utc);
  }

  /// Advisory "has the server seen my latest edit" indicator for sync-status
  /// UI. The sync queue remains the authoritative pending-work source
  /// (Database Architecture §2.9.2).
  bool get isSynced =>
      serverUpdatedAt != null && !updatedAt.isAfter(serverUpdatedAt!);
}
