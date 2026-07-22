import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';

part 'tag.freezed.dart';

/// A freeform user-defined label attachable to goals and habits via their
/// `tagIds` lists (Hive typeId: `HiveTypeIds.tag`).
///
/// Lives in `core/domain`: tags are pure organizational vocabulary shared
/// across features, referenced only by id (DDD: cross-aggregate reference).
@freezed
abstract class Tag with _$Tag {
  @Assert('name.trim().isNotEmpty', 'a tag needs a name')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Tag({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// The label text. Non-empty by invariant.
    required String name,

    /// Optional display color (hex); theme default when null.
    String? colorHex,
  }) = _Tag;
}
