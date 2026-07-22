import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:himmah/core/domain/sync_meta.dart';

part 'attachment.freezed.dart';

/// What kind of aggregate an [Attachment] belongs to
/// (Hive typeId: `HiveTypeIds.attachmentOwnerType`).
enum AttachmentOwnerType {
  /// A journal entry (PRD FR-8.2 attachments).
  journalEntry,

  /// A goal.
  goal,

  /// A goal comment.
  comment,

  /// The user profile (photo).
  profile,
}

/// Upload lifecycle of an [Attachment]
/// (Hive typeId: `HiveTypeIds.attachmentStatus`).
enum AttachmentStatus {
  /// Captured locally; queued for Firebase Storage upload.
  pendingUpload,

  /// Uploaded; [Attachment.remotePath] is authoritative.
  uploaded,

  /// Upload failed after retries; surfaced via sync-status UI.
  failed,
}

/// A file attached to another aggregate — **reserved for a future
/// milestone** (PRD FR-8.2); modeled now so ids can be referenced
/// (e.g. `JournalEntry.attachmentIds`) without later shape changes.
/// Hive typeId: `HiveTypeIds.attachment`.
///
/// Offline-first shape: the binary lands locally first ([localPath]),
/// uploads in the background, and [remotePath] (Firebase Storage) becomes
/// authoritative — mirroring the data sync model (ADR-010).
@freezed
abstract class Attachment with _$Attachment {
  @Assert('fileName.trim().isNotEmpty', 'an attachment needs a file name')
  @Assert('sizeBytes >= 0', 'sizeBytes cannot be negative')
  // Non-const by design: the @Assert invariants above are runtime
  // checks, not potentially-constant expressions (Stack Lock rev 1.7).
  factory Attachment({
    /// UUIDv7 identity.
    required String id,

    /// Sync envelope.
    required SyncMeta meta,

    /// Which aggregate kind owns this file.
    required AttachmentOwnerType ownerType,

    /// The owning aggregate's id.
    required String ownerId,

    /// Original file name.
    required String fileName,

    /// MIME type (e.g. `image/jpeg`).
    required String mimeType,

    /// Size in bytes.
    required int sizeBytes,

    /// Device-local path while pending or cached.
    String? localPath,

    /// Firebase Storage path once uploaded.
    String? remotePath,

    /// Upload lifecycle.
    @Default(AttachmentStatus.pendingUpload) AttachmentStatus status,
  }) = _Attachment;
}
