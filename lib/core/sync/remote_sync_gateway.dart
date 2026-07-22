/// The sync engine's only view of the remote store — a deliberately thin
/// seam so the engine, queue, and repositories stay pure Dart and fully
/// unit-testable; `FirestoreSyncGateway` is the one production
/// implementation and the **only `cloud_firestore` import in the
/// codebase** (Database Architecture §2.1.5).
library;

/// A remote document with envelope instants already normalized to
/// ISO-8601 strings (the gateway owns Timestamp↔ISO conversion).
class RemoteDocument {
  /// Creates the normalized view.
  const RemoteDocument({
    required this.id,
    required this.data,
    this.serverUpdatedAtIso,
    this.writerDeviceId,
  });

  /// Document id.
  final String id;

  /// Document fields, envelope instants as ISO strings.
  final Map<String, dynamic> data;

  /// The authoritative server `updatedAt`, ISO.
  final String? serverUpdatedAtIso;

  /// Envelope `by` — the writing device (echo-suppression).
  final String? writerDeviceId;
}

/// Remote operations the sync engine needs — nothing more.
///
/// Contract: [setMerged] performs a **merge write** (per-field LWW by
/// construction, Database Architecture §2.9.3), converts envelope ISO
/// strings to native timestamps, and **always injects the
/// server-authoritative `updatedAt`** — callers must not send that key.
/// Implementations throw `AppException`s (`NetworkException` for
/// unreachability) so `mapExceptionToFailure` handles everything.
abstract interface class RemoteSyncGateway {
  /// Merge-writes [data] onto [documentPath].
  Future<void> setMerged({
    required String documentPath,
    required Map<String, dynamic> data,
  });

  /// Fetches one document, or `null` when absent.
  Future<RemoteDocument?> fetchDocument(String documentPath);

  /// Checkpoint-sweep query: documents in [collectionPath] with
  /// `updatedAt` strictly after [sinceIso] (or all, when null), ordered
  /// by `updatedAt` ascending, capped at [limit].
  Future<List<RemoteDocument>> fetchUpdatedSince({
    required String collectionPath,
    String? sinceIso,
    required int limit,
  });
}
